import Foundation
import Combine

// Raw values match the existing settings.json representation so users keep their preferences.
enum AppAppearance: Int, Codable, CaseIterable {
    case system, light, dark
}

enum AppLanguage: Int, Codable, CaseIterable {
    case chinese, english
}

enum Mp3Quality: Int, Codable, CaseIterable {
    case high, balanced, compact
}

struct AppSettings: Codable, Equatable {
    var appearance: AppAppearance = .system
    var language: AppLanguage = .chinese
    var outputDirectory = ""
    var quality: Mp3Quality = .high
    var bitrate = 0

    private enum CodingKeys: String, CodingKey {
        case appearance = "Appearance"
        case language = "Language"
        case outputDirectory = "OutputDirectory"
        case quality = "Quality"
        case bitrate = "Bitrate"
    }

    init() {}

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        appearance = (try? values.decode(AppAppearance.self, forKey: .appearance)) ?? .system
        language = (try? values.decode(AppLanguage.self, forKey: .language)) ?? .chinese
        outputDirectory = (try? values.decode(String.self, forKey: .outputDirectory)) ?? ""
        quality = (try? values.decode(Mp3Quality.self, forKey: .quality)) ?? .high
        let storedBitrate = (try? values.decode(Int.self, forKey: .bitrate)) ?? 0
        bitrate = [0, 128, 192, 256, 320].contains(storedBitrate) ? storedBitrate : 0
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(appearance, forKey: .appearance)
        try values.encode(language, forKey: .language)
        try values.encode(outputDirectory, forKey: .outputDirectory)
        try values.encode(quality, forKey: .quality)
        try values.encode(bitrate, forKey: .bitrate)
    }

    var encodingArguments: [String] {
        if bitrate != 0 { return ["-b:a", "\(bitrate)k"] }
        let qualityArgument = quality == .high ? "0" : quality == .balanced ? "2" : "5"
        return ["-q:a", qualityArgument]
    }
}

@MainActor
final class SettingsStore: ObservableObject {
    @Published private(set) var settings: AppSettings
    @Published var activeSettingsPage = "appearance"
    @Published private(set) var activeBatchID: UUID?
    private let fileURL: URL

    init(fileURL: URL? = nil) {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ToMP3", isDirectory: true)
        let resolvedURL = fileURL ?? support.appendingPathComponent("settings.json")
        self.fileURL = resolvedURL
        if let data = try? Data(contentsOf: resolvedURL), let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            settings = decoded
        } else {
            settings = AppSettings()
        }
    }

    func acquireBatch(_ id: UUID) -> Bool {
        guard activeBatchID == nil else { return false }
        activeBatchID = id
        return true
    }

    func releaseBatch(_ id: UUID) {
        if activeBatchID == id { activeBatchID = nil }
    }

    @discardableResult
    func update(_ change: (inout AppSettings) -> Void) -> String? {
        var updated = settings
        change(&updated)
        if ![0, 128, 192, 256, 320].contains(updated.bitrate) { updated.bitrate = 0 }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(updated).write(to: fileURL, options: .atomic)
            settings = updated
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}

struct FormatCategory: Identifiable {
    let name: String
    let extensions: [String]
    var id: String { name }
}

enum FormatCatalog {
    static let categories: [FormatCategory] = [
        .init(name: "网易云音乐", extensions: [".ncm"]),
        .init(name: "QQ 音乐", extensions: [
            ".qmc0", ".qmc2", ".qmc3", ".qmc4", ".qmc6", ".qmc8", ".qmcflac", ".qmcogg",
            ".mflac", ".mflac0", ".mflac1", ".mflaca", ".mflach", ".mflacl", ".mflacm",
            ".mgg", ".mgg0", ".mgg1", ".mgga", ".mggh", ".mggl", ".mggm", ".tkm", ".tm0", ".tm2", ".tm3", ".tm6"
        ]),
        .init(name: "酷狗音乐", extensions: [".kgm", ".kgma", ".kgm.flac", ".kgg", ".vpr", ".vpr.flac"]),
        .init(name: "酷我音乐", extensions: [".kwm"]),
        .init(name: "虾米音乐", extensions: [".xm"]),
        .init(name: "喜马拉雅", extensions: [".x2m", ".x3m"]),
        .init(name: "百度音乐", extensions: [".bkcmp3", ".bkcflac", ".bkcogg", ".bkcwav", ".bkcwma", ".bkcm4a", ".bkcape"]),
        .init(name: "咪咕音乐", extensions: [".mmp4"]),
        .init(name: "普通音频", extensions: [".flac", ".ogg", ".oga", ".opus", ".m4a", ".aac", ".wav", ".aiff", ".aif", ".wma", ".ape"]),
        .init(name: "视频", extensions: [".mp4", ".mkv", ".mov", ".avi", ".webm", ".flv", ".wmv", ".asf", ".m4v",
            ".mpg", ".mpeg", ".ts", ".mts", ".m2ts", ".3gp", ".3g2", ".vob", ".ogv", ".rm", ".rmvb"])
    ]

    static var count: Int { categories.reduce(0) { $0 + $1.extensions.count } }

    static func match(_ url: URL) -> FormatCategory? {
        let name = url.lastPathComponent.lowercased()
        return categories.first { category in category.extensions.contains(where: name.hasSuffix) }
    }

    static func isVideo(_ url: URL) -> Bool { match(url)?.name == "视频" }
}

enum JobState: String {
    case waiting, converting, done, failed, skipped, canceled
}

@MainActor
final class ConversionJob: ObservableObject, Identifiable {
    let id = UUID()
    let source: URL
    @Published var state: JobState = .waiting
    @Published var note = ""
    @Published var output: URL?

    init(source: URL) { self.source = source.standardizedFileURL }
    var name: String { source.lastPathComponent }
    var folder: String { source.deletingLastPathComponent().path }
}

struct ScannedSources {
    var candidates: [(url: URL, supported: Bool, fromDirectory: Bool)] = []
    var scannedDirectory = false
    var failedItem: (name: String, detail: String)?
}

enum SourceScanner {
    static func scan(_ urls: [URL]) -> ScannedSources {
        var result = ScannedSources()
        var batchSeen: Set<String> = []
        for url in urls {
            if Task.isCancelled { break }
            var isDirectory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else { continue }
            if isDirectory.boolValue {
                result.scannedDirectory = true
                var readError: (String, String)?
                guard let enumerator = FileManager.default.enumerator(
                    at: url, includingPropertiesForKeys: [.isDirectoryKey],
                    options: [.skipsHiddenFiles, .skipsPackageDescendants],
                    errorHandler: { failedURL, error in
                        if readError == nil {
                            readError = (failedURL.lastPathComponent, error.localizedDescription)
                        }
                        return false
                    }
                ) else { continue }
                do {
                    for case let child as URL in enumerator {
                        if Task.isCancelled { break }
                        let values = try child.resourceValues(forKeys: [.isDirectoryKey])
                        if values.isDirectory == true || FormatCatalog.match(child) == nil { continue }
                        let normalized = child.standardizedFileURL
                        if batchSeen.insert(normalized.path).inserted {
                            result.candidates.append((normalized, true, true))
                        }
                    }
                } catch {
                    if readError == nil { readError = (url.lastPathComponent, error.localizedDescription) }
                }
                if let readError, result.failedItem == nil {
                    result.failedItem = readError
                }
            } else {
                let normalized = url.standardizedFileURL
                if batchSeen.insert(normalized.path).inserted {
                    result.candidates.append((normalized, FormatCatalog.match(normalized) != nil, false))
                }
            }
        }
        return result
    }

    @MainActor
    static func merge(_ scanned: ScannedSources, into jobs: inout [ConversionJob],
                      knownPaths: inout Set<String>, language: AppLanguage) -> (added: Int, directoryAdded: Int) {
        if knownPaths.count != jobs.count {
            knownPaths = Set(jobs.map(\.source.path))
        }
        var newJobs: [ConversionJob] = []
        newJobs.reserveCapacity(scanned.candidates.count)
        var directoryAdded = 0
        for item in scanned.candidates where knownPaths.insert(item.url.path).inserted {
            let job = ConversionJob(source: item.url)
            if !item.supported {
                job.state = .skipped
                job.note = L10n.text("unsupported", language: language) + item.url.pathExtension
            }
            newJobs.append(job)
            if item.fromDirectory { directoryAdded += 1 }
        }
        if !newJobs.isEmpty {
            jobs.append(contentsOf: newJobs)
        }
        return (newJobs.count, directoryAdded)
    }
}

struct ConversionResult {
    let output: URL
    let detail: String
}

@MainActor
final class BatchOutputs {
    private var owners: [String: String] = [:]

    func check(_ target: URL, in directory: URL, source: URL, language: AppLanguage) throws {
        let key = Self.targetKey(target, in: directory)
        let sourceKey = source.standardizedFileURL.resolvingSymlinksInPath().path
        if let existing = owners[key], existing != sourceKey {
            throw ConversionFailure(message: L10n.text("targetConflict", language: language) + target.lastPathComponent)
        }
    }

    func claim(_ target: URL, in directory: URL, source: URL) {
        owners[Self.targetKey(target, in: directory)] = source.standardizedFileURL.resolvingSymlinksInPath().path
    }

    private static func targetKey(_ target: URL, in directory: URL) -> String {
        let resolvedDir = directory.standardizedFileURL.resolvingSymlinksInPath()
        let caseSensitive = (try? resolvedDir.resourceValues(forKeys: [.volumeSupportsCaseSensitiveNamesKey]).volumeSupportsCaseSensitiveNames) ?? false
        let name = caseSensitive ? target.lastPathComponent : target.lastPathComponent.lowercased()
        return resolvedDir.appendingPathComponent(name).path
    }
}

struct ConversionFailure: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

func isCanceled(_ error: Error) -> Bool { error is CancellationError || (error as? URLError)?.code == .cancelled }
