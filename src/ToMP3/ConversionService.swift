import Foundation
import AppKit
import Darwin

struct ProcessResult {
    let text: String
    let status: Int32
}

private enum ProcessFailure: LocalizedError {
    case launch(String)
    var errorDescription: String? {
        switch self {
        case .launch(let detail): return detail
        }
    }
}

private final class ProcessExit {
    private let lock = NSLock()
    private var status: Int32?
    private var waiter: CheckedContinuation<Int32, Never>?

    func finish(_ status: Int32) {
        lock.lock()
        let waiter = self.waiter
        if waiter == nil { self.status = status }
        self.waiter = nil
        lock.unlock()
        waiter?.resume(returning: status)
    }

    func wait() async -> Int32 {
        await withCheckedContinuation { continuation in
            lock.lock()
            if let status {
                lock.unlock()
                continuation.resume(returning: status)
            } else {
                waiter = continuation
                lock.unlock()
            }
        }
    }
}

enum ToolRunner {
    static func run(_ executable: URL, _ arguments: [String], input: Data? = nil) async throws -> ProcessResult {
        let process = Process()
        let stdout = Pipe()
        let stderr = Pipe()
        let stdin = input == nil ? nil : Pipe()
        process.executableURL = executable
        process.arguments = arguments
        process.standardOutput = stdout
        process.standardError = stderr
        if let stdin { process.standardInput = stdin }
        try Task.checkCancellation()

        let outReader = Task.detached { stdout.fileHandleForReading.readDataToEndOfFile() }
        let errReader = Task.detached { stderr.fileHandleForReading.readDataToEndOfFile() }
        let exit = ProcessExit()
        process.terminationHandler = { process in exit.finish(process.terminationStatus) }
        do { try process.run() }
        catch { throw ProcessFailure.launch("\(executable.lastPathComponent): \(error.localizedDescription)") }
        let inputWriter: Task<Void, Never>? = if let stdin, let input {
            Task.detached {
                stdin.fileHandleForWriting.write(input)
                try? stdin.fileHandleForWriting.close()
            }
        } else { nil }
        let status = await withTaskCancellationHandler {
            await exit.wait()
        } onCancel: {
            if process.isRunning {
                process.terminate()
                DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
                    if process.isRunning { _ = Darwin.kill(process.processIdentifier, SIGKILL) }
                }
            }
        }
        _ = await inputWriter?.value
        let output = await outReader.value
        let errors = await errReader.value
        try Task.checkCancellation()
        let text = [String(data: errors, encoding: .utf8), String(data: output, encoding: .utf8)]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
            .replacingOccurrences(of: #"\u001B\[[0-9;]*m"#, with: "", options: .regularExpression)
        return ProcessResult(text: text, status: status)
    }
}

@MainActor
final class ConversionService {
    static let shared = ConversionService()

    private var assets: URL {
        Bundle.main.resourceURL!.appendingPathComponent("Assets", isDirectory: true)
    }
    private var ffmpeg: URL { assets.appendingPathComponent("ffmpeg/ffmpeg") }
    private var ffprobe: URL { assets.appendingPathComponent("ffmpeg/ffprobe") }
    private var ncmdump: URL { assets.appendingPathComponent("ncmdump/ncmdump") }
    private var um: URL { assets.appendingPathComponent("um/um") }

    func checkQQLogin() async throws {
        _ = try await QqEkey.credentials()
    }

    func convert(source: URL, outputDirectory: URL, settings: AppSettings) async throws -> ConversionResult {
        try Task.checkCancellation()
        guard FormatCatalog.match(source) != nil else {
            throw ConversionFailure(message: L10n.text("unsupported", language: settings.language) + source.pathExtension)
        }
        for tool in [ffmpeg, ffprobe, ncmdump, um] where !FileManager.default.isExecutableFile(atPath: tool.path) {
            throw ConversionFailure(message: L10n.text("missingTools", language: settings.language) + " (\(tool.lastPathComponent))")
        }
        do { try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true) }
        catch { throw ConversionFailure(message: L10n.text("unwritable", language: settings.language) + " " + error.localizedDescription) }

        let work = outputDirectory.appendingPathComponent(".tomp3-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: false)
        defer {
            do { try FileManager.default.trashItem(at: work, resultingItemURL: nil) }
            catch { NSLog("ToMP3: intermediate files retained at %@ (%@)", work.path, error.localizedDescription) }
        }

        let decrypted: URL
        if source.pathExtension.lowercased() == "ncm" {
            decrypted = try await decryptNcm(source, work: work)
        } else if let category = FormatCatalog.match(source), category.name != "普通音频", category.name != "视频" {
            decrypted = try await decryptUm(source, work: work)
        } else {
            decrypted = source
        }

        try Task.checkCancellation()
        let probe = try await ToolRunner.run(ffprobe, [
            "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=codec_name",
            "-of", "default=noprint_wrappers=1:nokey=1", decrypted.path
        ])
        if probe.status != 0 {
            throw ConversionFailure(message: L10n.text("badAudio", language: settings.language) + probe.text)
        }
        let codec = probe.text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !codec.isEmpty else { throw ConversionFailure(message: L10n.text("noAudio", language: settings.language)) }

        let stem = decrypted.deletingPathExtension().lastPathComponent
        let target = outputDirectory.appendingPathComponent(stem + ".mp3")
        let encodedDir = work.appendingPathComponent("encoded", isDirectory: true)
        try FileManager.default.createDirectory(at: encodedDir, withIntermediateDirectories: true)
        let staged = encodedDir.appendingPathComponent("final.mp3")
        var args = ["-nostdin", "-v", "error", "-y", "-i", decrypted.path,
                    "-map", "0:a:0", "-map", "0:v:disp:attached_pic?", "-map_metadata", "0", "-c:v", "copy", "-c:a"]
        args.append(codec == "mp3" ? "copy" : "libmp3lame")
        if codec != "mp3" { args += settings.encodingArguments }
        args += ["-id3v2_version", "3", "-f", "mp3", staged.path]
        let encoded = try await ToolRunner.run(ffmpeg, args)
        let stagedSize = (try? FileManager.default.attributesOfItem(atPath: staged.path)[.size] as? NSNumber)?.intValue ?? 0
        if encoded.status != 0 || stagedSize == 0 {
            throw ConversionFailure(message: L10n.text("encodeFailed", language: settings.language) + encoded.text)
        }

        let verified = try await ToolRunner.run(ffmpeg, [
            "-nostdin", "-v", "error", "-xerror", "-i", staged.path, "-map", "0:a:0", "-f", "null", "-"
        ])
        guard verified.status == 0 else {
            throw ConversionFailure(message: L10n.text("verifyFailed", language: settings.language) + verified.text)
        }
        try Task.checkCancellation()
        let existed = FileManager.default.fileExists(atPath: target.path)
        let result = staged.path.withCString { sourcePath in
            target.path.withCString { targetPath in Darwin.rename(sourcePath, targetPath) }
        }
        guard result == 0 else {
            throw ConversionFailure(message: L10n.text("unwritable", language: settings.language) + " " + String(cString: strerror(errno)))
        }
        return ConversionResult(output: target, detail: existed ? "覆盖了已存在的同名文件" : "")
    }

    private func decryptNcm(_ source: URL, work: URL) async throws -> URL {
        let result = try await ToolRunner.run(ncmdump, [source.path, "-o", work.path])
        guard !Task.isCancelled else { throw CancellationError() }
        for line in result.text.split(separator: "\n") where line.hasPrefix("[Done]") {
            guard let arrow = line.range(of: "-> '") else { continue }
            let tail = line[arrow.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
            let path = tail.last == "'" ? String(tail.dropLast()) : String(tail)
            if FileManager.default.fileExists(atPath: path) { return URL(fileURLWithPath: path) }
        }
        let reason = result.text.split(separator: "\n").first { $0.hasPrefix("[Error]") || $0.hasPrefix("[Exception]") }
        throw ConversionFailure(message: String(reason ?? Substring("ncmdump 没有输出")))
    }

    private func decryptUm(_ source: URL, work: URL) async throws -> URL {
        let first = await runUm(source, work: work)
        if case .success(let path) = first { return path }
        try Task.checkCancellation()
        guard QqEkey.isMusicEx(source) else { throw ConversionFailure(message: umMessage(first)) }
        do {
            let copy = try await QqEkey.rawKeyCopy(source, work: work)
            switch await runUm(copy, work: work) {
            case .success(let path): return path
            case .failure(let message): throw ConversionFailure(message: "取到 QQ 音乐密钥后仍解密失败：" + message)
            }
        } catch let failure as ConversionFailure {
            throw failure
        } catch {
            if Task.isCancelled { throw CancellationError() }
            throw ConversionFailure(message: error.localizedDescription)
        }
    }

    private enum UmResult {
        case success(URL)
        case failure(String)
    }

    private func runUm(_ source: URL, work: URL) async -> UmResult {
        do {
            let result = try await ToolRunner.run(um, ["--overwrite", "-o", work.path, source.path])
            for line in result.text.split(separator: "\n") {
                let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
                guard fields.count >= 4 else { continue }
                if fields[2] == "successfully converted",
                   let data = String(fields[3]).data(using: .utf8),
                   let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let path = object["destination"] as? String,
                   FileManager.default.fileExists(atPath: path) {
                    return .success(URL(fileURLWithPath: path))
                }
                if fields[2] == "run app failed",
                   let data = String(fields[3]).data(using: .utf8),
                   let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let message = object["error"] as? String {
                    return .failure(message)
                }
            }
            return .failure(result.text.isEmpty ? "um 没有输出" : result.text)
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    private func umMessage(_ result: UmResult) -> String {
        guard case .failure(let message) = result else { return "" }
        return message.contains("no any decoder can resolve the file")
            ? "um 认不出这个文件：可能不是加密音频，或者密钥在客户端数据库里（如酷狗 kgg）"
            : message
    }
}

private enum QqEkey {
    private struct MusicExTag {
        let size: Int
        let mid: String
        let fileName: String
    }

    private static let preferences = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Preferences/com.tencent.QQMusicMac.plist")

    static func isMusicEx(_ url: URL) -> Bool { readTag(url) != nil }

    private static func readTag(_ url: URL) -> MusicExTag? {
        guard let handle = try? FileHandle(forReadingFrom: url),
              let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let fileSize = attrs[.size] as? NSNumber, fileSize.int64Value >= 0xC0 else { return nil }
        defer { try? handle.close() }
        do {
            try handle.seek(toOffset: UInt64(fileSize.int64Value - 16))
            guard let footer = try handle.read(upToCount: 16), footer.count == 16,
                  footer[8..<16] == Data("musicex\0".utf8) else { return nil }
            let size = Int(UInt32(footer[0]) | UInt32(footer[1]) << 8 | UInt32(footer[2]) << 16 | UInt32(footer[3]) << 24)
            let version = UInt32(footer[4]) | UInt32(footer[5]) << 8 | UInt32(footer[6]) << 16 | UInt32(footer[7]) << 24
            guard version == 1, size >= 0xC0, Int64(size) <= fileSize.int64Value else { return nil }
            try handle.seek(toOffset: UInt64(fileSize.int64Value - Int64(size)))
            let metadataLength = 0x48 + 68
            guard let body = try handle.read(upToCount: metadataLength), body.count == metadataLength else { return nil }
            let mid = utf16Field(body, offset: 0x0C, length: 60)
            let name = utf16Field(body, offset: 0x48, length: 68)
            return MusicExTag(size: size, mid: mid, fileName: name)
        } catch { return nil }
    }

    private static func utf16Field(_ data: Data, offset: Int, length: Int) -> String {
        guard offset < data.count else { return "" }
        let bytes = data.subdata(in: offset..<min(offset + length, data.count))
        let value = String(data: bytes, encoding: .utf16LittleEndian) ?? ""
        return String(value.prefix { $0 != "\0" })
    }

    static func rawKeyCopy(_ source: URL, work: URL) async throws -> URL {
        guard let tag = readTag(source) else { throw ConversionFailure(message: "文件尾没有 musicex 元数据") }
        let (uin, authst, loginType) = try await credentials()
        let key = try await fetchEkey(tag: tag, uin: uin, authst: authst, loginType: loginType)
        guard !key.isEmpty, key.utf8.count <= 0xFFFF else { throw ConversionFailure(message: "QQ 音乐返回的密钥长度异常，无法解密") }
        let copy = work.appendingPathComponent(source.lastPathComponent)
        let input = try FileHandle(forReadingFrom: source)
        FileManager.default.createFile(atPath: copy.path, contents: nil)
        let destination = try FileHandle(forWritingTo: copy)
        defer { try? input.close(); try? destination.close() }
        let originalSize = (try FileManager.default.attributesOfItem(atPath: source.path)[.size] as? NSNumber)?.int64Value ?? 0
        let audioLength = originalSize - Int64(tag.size)
        var remaining = audioLength
        while remaining > 0 {
            try Task.checkCancellation()
            let bytes = try input.read(upToCount: Int(min(1 << 20, remaining))) ?? Data()
            guard !bytes.isEmpty else { throw ConversionFailure(message: "源文件读取被截断") }
            try destination.write(contentsOf: bytes)
            remaining -= Int64(bytes.count)
        }
        try destination.write(contentsOf: Data(key.utf8))
        let length = UInt32(key.utf8.count)
        let tail = Data([UInt8(length & 0xFF), UInt8((length >> 8) & 0xFF), UInt8((length >> 16) & 0xFF), UInt8((length >> 24) & 0xFF)])
        try destination.write(contentsOf: tail)
        return copy
    }

    static func credentials() async throws -> (String, String, String) {
        guard FileManager.default.fileExists(atPath: preferences.path) else {
            throw ConversionFailure(message: L10n.text("needLogin", language: .chinese))
        }
        let raw = try await ToolRunner.run(URL(fileURLWithPath: "/usr/bin/plutil"), [
            "-extract", "AutoLoginUserInfo", "raw", "-o", "-", preferences.path
        ])
        guard raw.status == 0,
              let archive = Data(base64Encoded: raw.text.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            throw ConversionFailure(message: L10n.text("needLogin", language: .chinese))
        }
        let xml = try await ToolRunner.run(URL(fileURLWithPath: "/usr/bin/plutil"), ["-convert", "xml1", "-o", "-", "-"], input: archive)
        guard xml.status == 0,
              let data = xml.text.data(using: .utf8),
              let root = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
              let objects = root["$objects"] as? [Any],
              let user = objects.compactMap({ $0 as? [String: Any] }).first(where: { $0["strAuthst"] != nil }) else {
            throw ConversionFailure(message: "读 QQ 音乐登录信息失败")
        }
        func field(_ name: String) -> String {
            guard let raw = user[name] else { return "" }
            let value: Any
            if let reference = raw as? [String: Any], let index = reference["CF$UID"] as? NSNumber,
               index.intValue >= 0, index.intValue < objects.count {
                value = objects[index.intValue]
            } else { value = raw }
            return String(describing: value is NSNull ? "" : value)
        }
        let uin = field("nUserId")
        let authst = field("strAuthst")
        guard !uin.isEmpty, !authst.isEmpty else {
            throw ConversionFailure(message: L10n.text("needLogin", language: .chinese))
        }
        let type = field("loginType")
        return (uin, authst, type.isEmpty ? "1" : type)
    }

    private static func fetchEkey(tag: MusicExTag, uin: String, authst: String, loginType: String) async throws -> String {
        let body: [String: Any] = [
            "comm": ["authst": authst, "ct": "19", "cv": "1859", "uin": uin, "tmeLoginType": loginType],
            "req_1": [
                "module": "music.vkey.GetEVkey", "method": "CgiGetEVkey",
                "param": ["filename": [tag.fileName], "guid": "10000", "songmid": [tag.mid],
                          "songtype": [1], "uin": uin, "loginflag": 1, "platform": "20", "ctx": 1]
            ]
        ]
        var request = URLRequest(url: URL(string: "https://u.y.qq.com/cgi-bin/musicu.fcg")!)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let data: Data
        let response: URLResponse
        do { (data, response) = try await URLSession.shared.data(for: request) }
        catch is CancellationError { throw CancellationError() }
        catch { throw ConversionFailure(message: L10n.text("qqFetchFailed", language: .chinese) + error.localizedDescription) }
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw ConversionFailure(message: "QQ 音乐接口返回 HTTP 错误，请稍后重试")
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let req = json["req_1"] as? [String: Any],
              let payload = req["data"] as? [String: Any],
              let items = payload["midurlinfo"] as? [[String: Any]], let item = items.first else {
            throw ConversionFailure(message: L10n.text("qqNoKey", language: .chinese))
        }
        if let key = item["ekey"] as? String, !key.isEmpty { return key }
        throw ConversionFailure(message: "QQ 音乐没给这首歌的密钥：确认登录的是下载账号且仍有歌曲权限")
    }
}
