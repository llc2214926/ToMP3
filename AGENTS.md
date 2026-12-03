# AGENTS.md

本文件约束 ToMP3 仓库中的 AI 编码协作。修改前阅读相关实现与工具说明，以当前源码为准。

## 沟通与改动原则

- 除代码、命令和被处理的原文外，使用中文。
- 多步骤任务先给简短计划；需求有实质歧义且仓库无法解答时再提问。
- 仅修改任务涉及内容，保持现有 Swift/SwiftUI 风格，不增加无关抽象或依赖。
- 用户已有改动必须保留；修复问题前沿调用路径找到共用根因。
- 不修改系统代理、VPN 或网络代理配置。
- 不主动激活应用或窗口，不抢占键鼠焦点。需要前台交互验证时先征得用户同意。

## 项目事实与入口

- 产品是原生 macOS 桌面应用，使用 Swift、SwiftUI 和必要的 AppKit；最低 macOS 12，仅支持 Apple Silicon。Windows、.NET、Avalonia、Linux、移动端均不属于支持范围。
- Xcode 项目：`src/ToMP3.xcodeproj`，scheme `ToMP3`。
- `src/ToMP3/NativeApp.swift`：应用入口、主工作台、设置页、关于页、原生文件面板和 Finder 操作。
- `src/ToMP3/Domain.swift`：设置持久化、格式目录、任务和转换结果模型。
- `src/ToMP3/Localization.swift`：中英文界面文案和已知错误翻译。
- `src/ToMP3/ConversionService.swift`：工具子进程、解密、MP3 转码/校验、QQ Music musicex 密钥获取。
- `src/ToMP3/Assets/`：ncmdump、um、ffmpeg/ffprobe、图标、完整对应源码、许可与构建信息。
- 用户偏好仅保存在 `~/Library/Application Support/ToMP3/settings.json`，不能保存 QQ 客户端凭据或歌曲密钥。

## 必须保持的行为

- 成功结果必须是经校验的实际 MP3；已有 MP3 音轨直接复制，不重复编码；其他编码使用内置 FFmpeg/libmp3lame 转为 MP3。
- `FormatCatalog` 是支持格式的唯一注册表；界面列表/数量从它派生。后缀匹配忽略大小写，支持 `.kgm.flac`、`.vpr.flac` 等复合后缀；加密格式优先于普通 `.flac`。`.mp3` 不认领。
- `.ncm` 走 ncmdump；其他已注册加密格式走 um；普通音频/视频不解密。视频仅取首条音轨并保留音频标签及附加封面。
- ncmdump 退出码不能证明成功；要求解析 `[Done]` 并验证产物存在。um 使用 `--overwrite`，以 `successfully converted` 日志的 `destination` 为准，不启用 `--update-metadata`。
- 子进程调用必须用 executable/arguments 数组，不经过 shell；同时排空 stdout/stderr，去除 ANSI 色码；取消时终止进程。不能把敏感凭据或密钥写入日志。
- 每个任务在输出目录下隔离临时产物。MP3 写入临时路径、检查非空并实际解码验证后，才以同卷原子替换目标。失败/取消时旧目标不变；源文件只读。转换结束将临时目录移入废纸篓，失败清理时如实留痕但不删除用户文件。
- 串行执行队列；启动批次时快照输出位置及编码设置；中途修改只作用于下批。重复路径去重，完成项不默认重跑，显式重新转换时清除旧状态和输出路径。
- 单独添加不支持文件应显示“跳过”；递归导入仅加入受支持格式并跳过隐藏文件名。取消文件选择不改变队列/设置。
- 外观、语言、输出位置、品质可保存/即时生效。保留原 JSON 字段和值兼容性（Appearance/Language/OutputDirectory/Quality/Bitrate；枚举数字兼容）；无效设置退回安全默认值。
- QQ musicex 只在普通 um 解密失败后尝试：校验文件尾，读取 `~/Library/Preferences/com.tencent.QQMusicMac.plist` 的 `AutoLoginUserInfo`，用系统 `plutil` 在内存中处理，再按原接口字段联网取 ekey。临时副本只进工作目录，仍由 um 解密；不实现私有解密算法，不缓存/记录凭据或 ekey。无登录、网络错误、无权限须有明确中文和英文指引；本机登录态检测不等于已验证有效期/歌曲权限。
- 文案须诚实说明非 MP3 转码有损、已内置工具、QQ musicex 需要联网及账户条件；不要宣称保留所有输入音质。
- 原生 macOS 应用菜单含关于和设置，设置快捷键为 ⌘,；原生 `NSOpenPanel` 一次多选文件和文件夹；系统标题栏/红黄绿按钮保留，Finder 定位使用 `NSWorkspace`。
- **视觉基准必须延续旧版 ToMP3 1.1 工作台**：主窗初始 1040×680、最小 900×640、顶栏 54pt、右栏 250pt；左边距 22/23/22/16pt、设置侧栏 158pt、设置窗初始 760×556、最小 700×530、左导航 158pt、顶栏 54pt。浅色颜色使用 `#F5F7FA` 窗底、`#FFFFFF` 卡片、`#F8FAFD` 次底、`#E1E7F0` 边框、`#202C40` 主字、`#65768F` 次字、`#3469E8` 主色、`#EAF1FF` 蓝底、`#315EC6` 蓝字、`#20834C` 成功、`#BC353E` 危险；暗色对应值维护在 `LegacyStyle.swift`。字体优先 PingFang SC；全局 13pt，工作台标题 22pt，设置页标题 17pt，说明 11pt/18pt 行距，小字 10.5pt/17pt，表格行 59pt，按钮高 40/32pt、圆角 9pt。不能回退到跟随系统强调色的默认蓝按钮或系统默认排版。
- Xcode 构建设置是版本号的单一来源；About 从生成的 app bundle Info.plist 动态读取，不能另行硬编码。

## 依赖与许可

- 保留内置 macOS arm64 ncmdump、um、FFmpeg/ffprobe、`ncmdump` 所需的 `libtag.2.dylib` 及相邻相对加载关系。
- 调整第三方工具版本、参数或构建配置前，阅读对应 `Assets/*/README.md`、FFmpeg `NOTICE.txt` 和 `build.sh`。保留许可、来源、校验值及满足再构建要求的对应源码。
- 运行时只从 app bundle 的 `Contents/Resources/Assets/` 查找工具；不从 PATH、Homebrew 或开发机绝对路径回退。

## 构建与验证

在仓库根目录运行，需可用的 Xcode/macOS SDK：

```bash
xcodebuild -project src/ToMP3.xcodeproj -scheme ToMP3 -configuration Release \
  -destination 'platform=macOS' -derivedDataPath artifacts/DerivedData build
```

构建产物在 `artifacts/DerivedData/Build/Products/Release/ToMP3.app`。不得直接修改构建输出修复问题。

- 每个代码变更至少执行构建；并验证影响路径。文案/README-only 改动可做引用、命令及支持列表一致性核对。
- 转换核心的验证至少覆盖普通音频转码得到真实 MP3、MP3 不重复编码、失败/取消不破坏旧目标、复合扩展名匹配、工具输出日志解析及子进程取消。加密格式变更需要有权使用的真实样例副本；没有样例时明确写出未验证项，不宣称通过。
- QQ musicex 路径须使用真实 `.mflac`/`.mgg` 副本跑通到 MP3，并独立验证无登录态的指引。缺网络、客户端登录或歌曲权限时如实注明未验证。
- 本地可写验证代码，但仓库中的所有测试代码、测试专用辅助文件和 mock/fixture 均必须排除在 Git 提交外；不得为提交绕过忽略规则。不得删除或丢弃用户已有测试改动。
- 发布/分发包应检查内置工具及动态库均为 macOS arm64、`vtool -show-build` 显示 `minos` 不高于 `12.0`（与 `LSMinimumSystemVersion` 一致）、ncmdump 相对动态库可加载且无开发机绝对依赖；将 app 复制到另一路径后再验证工具查找和运行。
- 交付说明包含改动、实际验证命令及未验证项；不编造构建、UI 或转换结果。
