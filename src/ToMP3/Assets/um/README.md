# Unlock Music CLI (`um`)

The bundled tool is the CLI from [Unlock Music](https://git.unlock-music.dev/um/cli), tag `v0.2.12` (`unlock-music.dev/cli`). It is kept as a separate executable; ToMP3 does not rewrite its private-format decryption algorithms.

- Version: `Unlock Music CLI version v0.2.12`
- Target: macOS arm64, executable `um`
- License: MIT (text below)
- Source archive: downloaded from the official Go module proxy at `proxy.golang.org` for `unlock-music.dev/cli/@v/v0.2.12.zip`.

## Registered encrypted formats

The app passes supported encrypted formats to `um`; regular audio formats are sent directly to FFmpeg instead.

| Music service | Extensions |
|---|---|
| QQ Music | `qmc0 qmc2 qmc3 qmc4 qmc6 qmc8 qmcflac qmcogg mflac mflac0 mflac1 mflaca mflach mflacl mflacm mgg mgg0 mgg1 mgga mggh mggl mggm tkm tm0 tm2 tm3 tm6` |
| KuGou | `kgm kgma kgm.flac kgg vpr vpr.flac` |
| Kuwo | `kwm` |
| Xiami | `xm` |
| Ximalaya | `x2m x3m` |
| Baidu Music | `bkcmp3 bkcflac bkcogg bkcwav bkcwma bkcm4a bkcape` |
| Migu Music | `mmp4` |

Some KuGou `.kgg` files need a client database and may not be decryptable. Newer QQ Music `.mflac`/`.mgg` files can use `musicex` metadata with no key in the file. The bundled `um` release does not retrieve that key itself; ToMP3 may request an ekey using the local QQ Music sign-in and network access, create a temporary keyed copy, then still use `um` to decrypt. The original file is left unchanged. The key is not stored or logged.

## Build the bundled executable

The binary is built from the official Go module source on macOS. Install Go for development builds; users of the app do not need Go.

```bash
mkdir -p artifacts/um-build && cd artifacts/um-build
curl -sSL -o um.zip "https://proxy.golang.org/unlock-music.dev/cli/@v/v0.2.12.zip"
unzip -q um.zip
cp -R "unlock-music.dev/cli@v0.2.12" umsrc
chmod -R u+w umsrc
cd umsrc
CGO_ENABLED=0 GOOS=darwin GOARCH=arm64 \
  go build -trimpath -ldflags="-s -w -X main.AppVersion=v0.2.12" -o ../um ./cmd/um
```

A downloaded binary may carry `com.apple.quarantine` and be terminated by macOS. Verify the source and clear that attribute on the local build before use:

```bash
xattr -c src/ToMP3/Assets/um/um
```

## Invocation and result handling

```bash
um --overwrite -o <output-directory> <file>
```

`--overwrite` is required because without it an existing output can be skipped while the command exits successfully. The app treats the `successfully converted` log's JSON `destination` as the decrypted path, then separately creates and validates the final MP3. Log output is written to stderr in zap's tab-separated format; messages may contain ANSI color codes. `--update-metadata` is not used because it depends on a separately installed FFmpeg.

## MIT License

```
MIT License

Copyright (c) 2020-2021 Unlock Music

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
