import Foundation

enum L10n {
    private static let strings: [String: (String, String)] = [
        "appSubtitle": ("音频 / 视频 → MP3", "Audio / video → MP3"),
        "tagline": ("音频 / 视频 → MP3", "Audio / video → MP3"),
        "workspace": ("转换工作台", "Conversion workspace"),
        "workspaceHint": ("所有任务集中在这里，转换参数随手可调。", "Manage your queue and conversion options in one place."),
        "addFilesFolders": ("添加文件 / 文件夹", "Add files / folders"),
        "queue": ("转换列表", "Conversion queue"),
        "removeSelected": ("移除选中", "Remove selected"),
        "clear": ("清空", "Clear"),
        "fileName": ("文件名", "File name"),
        "status": ("状态", "Status"),
        "details": ("说明", "Details"),
        "emptyTitle": ("把音频或视频拖到这里", "Drop audio or video here"),
        "emptyHint": ("也可以添加整个文件夹", "You can also add an entire folder"),
        "dropHint": ("还可以继续拖入文件或文件夹", "Drop more files or folders here"),
        "output": ("输出位置", "Output location"),
        "options": ("本次转换", "Conversion options"),
        "sameFolder": ("与源文件同目录", "Same as source"),
        "sameFolderHint": ("每个 MP3 与对应源文件放在一起。", "Save each MP3 alongside its source."),
        "customFolder": ("统一保存到指定文件夹", "Save all files to one folder"),
        "customFolderHint": ("所有 MP3 统一保存到此文件夹。", "Save all MP3 files in this folder."),
        "chooseFolder": ("选择文件夹…", "Choose folder…"),
        "selectSources": ("选择文件夹 / 文件", "Select files / folders"),
        "select": ("选择", "Select"),
        "selectHint": (
            "可同时选择音频、视频文件和文件夹；按住 Command 多选，文件夹会递归查找支持的格式。",
            "Select audio, video, and folders together. Hold Command to select multiple items. Folders are scanned recursively."
        ),
        "selectOutput": ("转换结果放到这里", "Choose an output folder"),
        "changeLocation": ("更改位置", "Change location"),
        "quality": ("压缩品质", "Audio quality"),
        "high": ("高", "High"),
        "balanced": ("标准", "Balanced"),
        "compact": ("小体积", "Compact"),
        "highQuality": ("高品质 · VBR 0", "High quality · VBR 0"),
        "balancedQuality": ("标准品质 · VBR 2", "Balanced · VBR 2"),
        "compactQuality": ("小体积 · VBR 5", "Compact · VBR 5"),
        "bitrate": ("固定码率", "Fixed bitrate"),
        "useVbr": ("使用 VBR 预设", "Use VBR preset"),
        "copyHint": ("已有 MP3 音轨直接复制，不重复编码。", "MP3 audio is copied without re-encoding."),
        "lossyHint": (
            "其他音轨转为 MP3 属于有损转换；更高品质不能恢复源文件已丢失的细节。",
            "Encoding other audio to MP3 is lossy; higher quality cannot restore detail already lost."
        ),
        "start": ("开始转换", "Start conversion"),
        "stop": ("停止转换", "Stop conversion"),
        "openOutput": ("打开输出目录", "Open output folder"),
        "keepSource": (
            "保留源文件 · 校验成功后才替换同名输出",
            "Sources kept · Existing outputs replaced only after validation"
        ),
        "formats": ("支持的格式", "Supported formats"),
        "supportedCount": ("支持 %d 种格式", "Supports %d formats"),
        "settings": ("设置…", "Settings…"),
        "settingsTitle": ("设置", "Settings"),
        "about": ("关于 ToMP3", "About ToMP3"),
        "appearanceLanguage": ("外观与语言", "Appearance & language"),
        "appearanceTitle": ("选择你喜欢的外观", "Make it feel like you"),
        "appearanceHint": ("主题即时生效，语言独立选择。", "Theme and language changes apply immediately."),
        "systemHint": ("跟随系统时，主题随系统深浅色自动切换。系统文件对话框和系统菜单项的语言由操作系统决定。", "System theme follows your device. System dialogs and system-owned menu items follow the OS language."),
        "theme": ("主题", "Theme"),
        "system": ("跟随系统", "System"),
        "light": ("浅色", "Light"),
        "dark": ("深色", "Dark"),
        "language": ("界面语言", "Language"),
        "languageHint": ("默认中文，可选择英文。", "Chinese by default; English is also available."),
        "chinese": ("中文（简体）", "Chinese (Simplified)"),
        "english": ("English", "English"),
        "outputSettings": ("转换结果放在哪里", "Choose an output location"),
        "outputHint": ("默认输出位置会被记住，主窗口中也可以更改。", "Your default location is remembered and can be changed in the main window."),
        "overwrite": ("同名输出", "Existing outputs"),
        "overwriteValue": ("覆盖已有文件", "Replace existing files"),
        "overwriteHint": ("成功转换并校验后才替换；失败或取消保留旧文件。", "Replace only after validation. Failure or cancellation keeps the existing file."),
        "qualitySettings": ("音质与压缩", "Audio quality & compression"),
        "keys": ("密钥管理", "Key management"),
        "keySignIn": ("密钥与登录", "Keys & sign-in"),
        "keysTitle": ("密钥与客户端登录", "Keys & client sign-in"),
        "keysHint": ("需要密钥的 QQ 音乐文件使用客户端登录态按需获取。", "Use client sign-in credentials to request QQ Music keys when needed."),
        "highCard": ("高品质", "High quality"),
        "balancedCard": ("标准品质", "Balanced quality"),
        "qualityHint": ("用于非 MP3 音轨的编码。高品质为默认设置。", "Encoding quality for non-MP3 audio. High is the default."),
        "compactDetail": ("更节省空间", "Smaller files"),
        "balancedDetail": ("音质与体积平衡", "Quality / size balance"),
        "highDetail": ("优先保留细节", "Prioritize detail"),
        "vbrCompact": ("VBR · 质量 5", "VBR · Quality 5"),
        "vbrBalanced": ("VBR · 质量 2", "VBR · Quality 2"),
        "vbrHigh": ("VBR · 质量 0", "VBR · Quality 0"),
        "defaultQuality": ("默认 / 推荐", "Default / Recommended"),
        "vbrHint": (
            "VBR 根据声音内容分配码率，文件体积不固定。品质更高不意味着能恢复源文件已经丢失的细节。",
            "VBR allocates bitrate based on the content, so file sizes vary. Higher quality cannot restore detail already lost in the source."
        ),
        "bitrateHint": ("适合设备兼容或有固定码率要求的情况。", "For device compatibility or fixed-bitrate requirements."),
        "outputProtection": ("只写出真正的 MP3，不修改源文件。输出目录不可写时会明确提示，不会偷偷换到其他位置。", "Outputs are real MP3 files; sources stay unchanged. An unwritable destination is reported, never silently changed."),
        "copyLossyHint": (
            "解密或提取得到的音轨已是 MP3 时直接复制，不会重复编码；因此品质选项不改变这些文件。其他音轨转为 MP3 属于有损转换。",
            "MP3 audio is copied without re-encoding, so quality settings do not affect it. Encoding other audio to MP3 is lossy."
        ),
        "resetPage": ("恢复本页默认", "Reset this page"),
        "preferencesRemembered": ("设置下次启动仍保留", "Settings persist across launches"),
        "settingsSaved": ("自动保存 · 转换设置下次开始时生效", "Auto-save · Conversion changes apply to the next batch"),
        "busyOptions": ("本批次设置已固定；修改将在下次开始时生效。", "This batch uses fixed settings. Changes apply next time."),
        "saved": ("设置自动保存；转换途中修改只影响下次开始。", "Settings save automatically; changes during a batch apply next time."),
        "manageKeys": ("管理登录状态", "Manage sign-in"),
        "qqAuto": ("QQ 音乐 · 按需自动获取", "QQ Music · Automatic lookup"),
        "qqExplanation": (
            "新版 QQ 音乐文件需要联网换取密钥；使用本机客户端登录态。",
            "Newer QQ Music files require an online key lookup using local client sign-in."
        ),
        "checkLogin": ("重新检测", "Check again"),
        "notChecked": ("尚未检测", "Not checked"),
        "checking": ("正在检测…", "Checking…"),
        "loginAvailable": ("已找到本机登录态", "Local sign-in found"),
        "loginDetail": (
            "只确认本机有登录信息；有效期和歌曲权限会在转换时验证。",
            "Only local sign-in is checked here; expiry and song permissions are verified during conversion."
        ),
        "loginHelp": ("登录指引", "Sign-in help"),
        "loginGuide": (
            "1. 打开 QQ 音乐客户端并登录下载歌曲的账号。\n2. 回到 ToMP3 重试转换。\n3. 如仍失败，请在客户端重新登录并确认账号有歌曲权限。",
            "1. Open QQ Music and sign in with the account that downloaded the songs.\n"
            + "2. Return to ToMP3 and retry.\n"
            + "3. If it still fails, sign in again and confirm the account has access to the songs."
        ),
        "keyPrivacy": (
            "凭据只在内存中使用，不显示、不保存到设置或日志，也不缓存歌曲密钥；不会修改客户端数据。",
            "Credentials stay in memory and are never shown, saved, or cached as song keys. Client data is not modified."
        ),
        "version": ("版本", "Version"),
        "versionLine": ("版本 %@（构建 %@）", "Version %@ (build %@)"),
        "aboutSubtitle": ("音视频转 MP3 工具", "Audio & video to MP3"),
        "aboutDescription": (
            "批量解密、转码音频，或提取视频首条音轨，统一输出 MP3。支持文件夹导入、品质设置和中英文界面。",
            "Batch decrypt and convert audio, or extract the first audio track from video. Includes folder import, quality settings, and Chinese and English interfaces."
        ),
        "aboutPlatform": ("macOS · Apple Silicon · 支持 %d 种格式", "macOS · Apple silicon · Supports %d formats"),
        "bundledTools": ("内置 ncmdump、Unlock Music 与 FFmpeg。", "Includes ncmdump, Unlock Music, and FFmpeg."),
        "mp3Lossy": (
            "最终输出为 MP3。已有 MP3 不重复编码，其他格式转码有损。",
            "Outputs are MP3. Existing MP3 audio is not re-encoded; other formats are transcoded lossily."
        ),
        "fileCount": ("%d 个文件", "%d files"),
        "batchSummary": ("完成 %d · 失败 %d · 等待 %d", "%d done · %d failed · %d waiting"),
        "extraSummary": (" · 跳过 %d · 取消 %d", " · %d skipped · %d canceled"),
        "convertingFile": ("正在转换 %d/%d · %@", "Converting %d/%d · %@"),
        "stopping": ("正在停止…", "Stopping…"),
        "noFiles": ("还没有文件", "No files yet"),
        "allDone": ("都转完了，右键“重新转换”可重跑。", "All done. Use “Convert again” in the context menu to rerun a file."),
        "noOutput": ("还没有可打开的输出目录", "No output folder is available yet"),
        "noSupportedFiles": ("文件夹中没有支持的音频或视频文件", "No supported audio or video files found in the folder"),
        "batchBusy": ("另一个窗口正在转换，请等待当前批次完成", "Another window is converting. Wait for the current batch to finish."),
        "unsupported": ("不支持此文件格式：", "Unsupported file format: "),
        "targetConflict": (
            "与本批次已输出文件重名，已保留第一份：",
            "Output name conflicts with an earlier file in this batch; kept the first output: "
        ),
        "readFailed": ("无法读取 %@：%@", "Cannot read %@: %@"),
        "openFailed": ("无法打开位置：%@", "Cannot open location: %@"),
        "copy": ("复制", "Copy"),
        "reveal": ("在访达中显示", "Show in Finder"),
        "redo": ("重新转换", "Convert again"),
        "unwritable": ("输出位置不可写，请选择其他文件夹。", "The output location is not writable. Choose another folder."),
        "saveFailed": ("设置保存失败：%@", "Could not save settings: %@"),
        "needLogin": (
            "需要 QQ 音乐客户端的登录态：请打开 QQ 音乐，用下载这些歌的账号登录一次，再回来重新转换",
            "Open QQ Music and sign in with the account that downloaded these songs, then retry."
        ),
        "missingTools": ("应用内置转换工具缺失，请重新安装完整的 ToMP3", "Bundled conversion tools are missing. Reinstall ToMP3."),
        "noAudio": ("文件中没有可提取的音轨，请选择包含音频的文件", "No audio track found. Choose a file that contains audio."),
        "badAudio": ("无法识别文件中的音频：", "Cannot identify the audio: "),
        "encodeFailed": ("MP3 转码失败：", "MP3 encoding failed: "),
        "verifyFailed": ("MP3 校验失败：", "MP3 validation failed: "),
        "qqNoKey": (
            "QQ 音乐接口没返回密钥信息，登录可能已过期：在客户端重新登录后重试",
            "QQ Music returned no key information. Sign in again through the client, then retry."
        ),
        "qqPermission": ("QQ 音乐没给这首歌的密钥", "QQ Music did not grant a key for this song"),
        "qqFetchFailed": ("联网取 QQ 音乐密钥失败：", "Could not retrieve a QQ Music key online: "),
        "qqTimeout": ("联网取 QQ 音乐密钥超时", "QQ Music key request timed out"),
        "umUnknown": (
            "um 认不出这个文件：可能不是加密音频，或者密钥在客户端数据库里（如酷狗 kgg）",
            "This file could not be decrypted. It may require an unsupported client key database."
        ),
        "stopped": ("已取消", "Canceled"),
        "waiting": ("等待", "Waiting"),
        "converting": ("转换中", "Converting"),
        "done": ("完成", "Done"),
        "closeWindow": ("关闭", "Close"),
        "menuHide": ("隐藏 ToMP3", "Hide ToMP3"),
        "menuHideOthers": ("隐藏其他", "Hide Others"),
        "menuShowAll": ("显示全部", "Show All"),
        "menuQuit": ("退出 ToMP3", "Quit ToMP3"),
        "menuEdit": ("编辑", "Edit"),
        "menuUndo": ("撤销", "Undo"),
        "menuRedo": ("重做", "Redo"),
        "menuCut": ("剪切", "Cut"),
        "menuCopy": ("复制", "Copy"),
        "menuPaste": ("粘贴", "Paste"),
        "menuSelectAll": ("全选", "Select All"),
        "menuWindow": ("窗口", "Window"),
        "menuMinimize": ("最小化", "Minimize"),
        "menuZoom": ("缩放", "Zoom"),
        "menuBringAllToFront": ("前置全部窗口", "Bring All to Front"),
        "failed": ("失败", "Failed"),
        "skipped": ("跳过", "Skipped"),
        "canceled": ("取消", "Canceled")
    ]

    static func text(_ key: String, language: AppLanguage) -> String {
        guard let pair = strings[key] else { return key }
        return language == .english ? pair.1 : pair.0
    }

    static func format(_ key: String, language: AppLanguage, _ arguments: CVarArg...) -> String {
        String(format: text(key, language: language), locale: Locale(identifier: "en_US_POSIX"), arguments: arguments)
    }

    static func category(_ name: String, language: AppLanguage) -> String {
        guard language == .english else { return name }
        let names = [
            "网易云音乐": "NetEase", "QQ 音乐": "QQ Music", "酷狗音乐": "KuGou",
            "酷我音乐": "Kuwo", "虾米音乐": "Xiami", "喜马拉雅": "Ximalaya",
            "百度音乐": "Baidu", "咪咕音乐": "Migu", "普通音频": "Audio", "视频": "Video"
        ]
        return names[name] ?? name
    }

    static func state(_ state: JobState, language: AppLanguage) -> String {
        text(state.rawValue, language: language)
    }

    static func error(_ message: String, language: AppLanguage) -> String {
        guard language == .english else { return message }
        let fullMessages: [(String, String)] = [
            ("QQ 音乐接口返回 HTTP 错误", "QQ Music returned an HTTP error. Please retry later."),
            ("文件尾没有 musicex 元数据", "No musicex metadata found"),
            ("QQ 音乐返回的密钥长度异常，无法解密", "QQ Music returned an invalid key length"),
            ("源文件读取被截断", "Source file was truncated"),
            ("读 QQ 音乐登录信息失败", "Cannot read QQ Music sign-in information"),
            ("ncmdump 没有输出", "ncmdump produced no output"),
            ("um 没有输出", "um produced no output"),
            ("um 认不出这个文件", text("umUnknown", language: language)),
            ("文件中没有可提取的音轨", text("noAudio", language: language)),
            ("需要 QQ 音乐客户端的登录态", text("needLogin", language: language)),
            ("QQ 音乐接口没返回密钥信息", text("qqNoKey", language: language)),
            ("联网取 QQ 音乐密钥超时", text("qqTimeout", language: language)),
            ("已取消", text("stopped", language: language)),
            ("覆盖了已存在的同名文件", "Replaced an existing file"),
            ("QQ 音乐没给这首歌的密钥", text("qqPermission", language: language)
                + ". Check that the downloading account is signed in and has song/subscription access.")
        ]
        for (prefix, translation) in fullMessages where message.hasPrefix(prefix) {
            return translation
        }
        let prefixes: [(String, String)] = [
            ("找不到内置 ncmdump（", "Bundled ncmdump is missing ("),
            ("找不到内置 um（", "Bundled um is missing ("),
            ("应用内置转换工具缺失，请重新安装完整的 ToMP3", text("missingTools", language: language)),
            ("应用内置 FFmpeg 文件缺失", text("missingTools", language: language)),
            ("输出位置不可写，请选择其他文件夹。", text("unwritable", language: language)),
            ("取到 QQ 音乐密钥后仍解密失败：", "Decryption failed after retrieving a QQ Music key: "),
            ("不支持此文件格式：", text("unsupported", language: language)),
            ("与本批次已输出文件重名，已保留第一份：", text("targetConflict", language: language)),
            ("无法识别文件中的音频：", text("badAudio", language: language)),
            ("MP3 转码失败：", text("encodeFailed", language: language)),
            ("MP3 校验失败：", text("verifyFailed", language: language)),
            ("联网取 QQ 音乐密钥失败：", text("qqFetchFailed", language: language))
        ]
        for (prefix, translation) in prefixes where message.hasPrefix(prefix) {
            return translation + message.dropFirst(prefix.count)
        }
        return message
    }
}
