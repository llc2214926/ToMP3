# ToMP3

中文 | [English](README.md)

ToMP3 是一款原生 macOS 应用，可将音乐平台的加密文件、普通音频和视频中的音轨**真正转换为 MP3**。支持 Apple Silicon Mac 和 macOS 12 及以上版本。

应用不会只改扩展名：已有 MP3 音轨直接复制，不重复编码；其他音轨会转码为 MP3。MP3 转码有损，无法恢复源文件已经丢失的细节。

## 功能

- 批量添加文件和文件夹，支持拖入文件，并按顺序逐个处理。
- 解密支持的音乐格式、转换常见音频，或提取视频的第一条音轨。
- 选择与源文件同目录或统一输出到指定文件夹。
- 选择高、标准、小体积 VBR 品质，或固定 128 / 192 / 256 / 320 kbps CBR。
- 界面支持中文和英文；外观可跟随系统或切换浅色、深色。
- 可停止当前批次；只有新 MP3 校验成功后才会替换已有同名输出。
- 可在访达中打开或定位文件；完成项保留在列表，只有明确重新转换才会重跑。

## 支持的格式

| 来源 | 格式 |
|---|---|
| 网易云音乐 | `.ncm` |
| QQ 音乐 | `.qmc0/2/3/4/6/8` `.qmcflac` `.qmcogg` `.mflac*` `.mgg*` `.tkm` `.tm0/2/3/6` |
| 酷狗音乐 | `.kgm` `.kgma` `.kgm.flac` `.kgg` `.vpr` `.vpr.flac` |
| 酷我音乐 | `.kwm` |
| 虾米音乐 | `.xm` |
| 喜马拉雅 | `.x2m` `.x3m` |
| 百度音乐 | `.bkc*` |
| 咪咕音乐 | `.mmp4` |
| 普通音频 | `.flac` `.ogg` `.oga` `.opus` `.m4a` `.aac` `.wav` `.aiff` `.aif` `.wma` `.ape` |
| 视频 | `.mp4` `.mkv` `.mov` `.avi` `.webm` `.flv` `.wmv` `.asf` `.m4v` `.mpg` `.mpeg` `.ts` `.mts` `.m2ts` `.3gp` `.3g2` `.vob` `.ogv` `.rm` `.rmvb` |

应用内置 ncmdump、Unlock Music、FFmpeg 和 MP3 编码器，无需另外安装转换工具。

### QQ 音乐说明

部分新版 `.mflac` 和 `.mgg` 文件需要联网换取密钥。ToMP3 使用这台 Mac 上已有的 QQ 音乐登录信息；登录账号须是下载歌曲的账号，且拥有歌曲权限。转换时 QQ 音乐客户端无需保持运行。本机存在登录信息不代表凭据仍有效，也不代表账号有歌曲权限。凭据不会显示，也不会写入 ToMP3 的设置或日志。部分需要客户端数据库的格式（包括某些 `.kgg`）可能无法解密。

## 使用

1. 把文件或文件夹拖入 ToMP3，或点击「添加文件 / 文件夹」。
2. 设置输出位置和 MP3 品质。
3. 点击「开始转换」，需要停止时点击「停止转换」。
4. 查看每个文件的结果；双击列表行或使用右键菜单在访达中定位文件。

通过 **ToMP3 → 设置…** 或快捷键 **⌘,** 打开设置，可更改外观、语言、输出位置、品质及 QQ 音乐登录指引。偏好保存在 `~/Library/Application Support/ToMP3/settings.json`。

## 从源码构建

需要安装包含 macOS SDK 的 Xcode。打开 `src/ToMP3.xcodeproj` 并构建 **ToMP3** scheme，或运行：

```bash
xcodebuild -project src/ToMP3.xcodeproj -scheme ToMP3 -configuration Release \
  -destination 'platform=macOS' -derivedDataPath artifacts/DerivedData build
```

应用包输出到 `artifacts/DerivedData/Build/Products/Release/ToMP3.app`。

## 许可

ToMP3 使用 [MIT 许可](LICENSE)。内置第三方工具的声明和许可文本位于 `src/ToMP3/Assets/` 及各工具的 README 中。
