# ToMP3

[中文](README.ZH.md) | English

ToMP3 is a native macOS app for turning encrypted music files, regular audio, and audio tracks in videos into **real MP3 audio**. It runs on Apple Silicon Macs with macOS 12 or later.

A file extension is never merely renamed: existing MP3 audio is copied without re-encoding; other audio is transcoded to MP3. MP3 transcoding is lossy and cannot restore detail already missing from the source.

## Features

- Batch-add files and folders, drag files into the queue, and process jobs one at a time.
- Decrypt supported music formats, convert common audio, or extract the first audio track from a video.
- Choose the source folder or a shared output folder.
- Select High, Balanced, or Compact VBR quality, or fixed 128 / 192 / 256 / 320 kbps CBR.
- Use Chinese or English and follow the system, light, or dark appearance.
- Cancel a running batch. Existing output files are replaced only after the new MP3 has been validated.
- Open or reveal files in Finder; completed jobs stay in the queue until explicitly converted again.

## Supported formats

| Source | Formats |
|---|---|
| NetEase Cloud Music | `.ncm` |
| QQ Music | `.qmc0/2/3/4/6/8` `.qmcflac` `.qmcogg` `.mflac*` `.mgg*` `.tkm` `.tm0/2/3/6` |
| KuGou | `.kgm` `.kgma` `.kgm.flac` `.kgg` `.vpr` `.vpr.flac` |
| Kuwo | `.kwm` |
| Xiami | `.xm` |
| Ximalaya | `.x2m` `.x3m` |
| Baidu Music | `.bkc*` |
| Migu Music | `.mmp4` |
| Regular audio | `.flac` `.ogg` `.oga` `.opus` `.m4a` `.aac` `.wav` `.aiff` `.aif` `.wma` `.ape` |
| Video | `.mp4` `.mkv` `.mov` `.avi` `.webm` `.flv` `.wmv` `.asf` `.m4v` `.mpg` `.mpeg` `.ts` `.mts` `.m2ts` `.3gp` `.3g2` `.vob` `.ogv` `.rm` `.rmvb` |

The app includes ncmdump, Unlock Music, FFmpeg and the MP3 encoder; users do not need to install conversion tools separately.

### QQ Music note

Some newer `.mflac` and `.mgg` files require an online key lookup. ToMP3 uses the QQ Music sign-in information already on this Mac; the QQ Music account must have downloaded and have access to the song. The client does not need to remain open. Local sign-in detection does not guarantee that credentials are current or that the account is entitled to a track. Credentials are not shown or stored in ToMP3 settings or logs. Formats that require an external client database, including some `.kgg` files, may not be decryptable.

## Use

1. Drop files or folders into ToMP3, or choose **Add files / folders**.
2. Set the output folder and MP3 quality.
3. Select **Start conversion**. Use **Stop conversion** to cancel.
4. Check the per-file result. Double-click a row or use its context menu to reveal a file in Finder.

Open **ToMP3 → Settings…** or press **⌘,** to change appearance, language, output, quality, or QQ Music sign-in guidance. Preferences are saved in `~/Library/Application Support/ToMP3/settings.json`.

## Build from source

Requires Xcode with the macOS SDK. Open `src/ToMP3.xcodeproj` and build the **ToMP3** scheme, or run:

```bash
xcodebuild -project src/ToMP3.xcodeproj -scheme ToMP3 -configuration Release \
  -destination 'platform=macOS' -derivedDataPath artifacts/DerivedData build
```

The app bundle is written to `artifacts/DerivedData/Build/Products/Release/ToMP3.app`.

## License

ToMP3 is licensed under the [MIT License](LICENSE). Notices and license texts for bundled third-party tools are in `src/ToMP3/Assets/` and their respective README files.
