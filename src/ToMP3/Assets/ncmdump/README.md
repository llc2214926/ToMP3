# ncmdump

[ncmdump](https://github.com/taurusxin/ncmdump) is the upstream C++ decoder for NetEase Cloud Music `.ncm` files. ToMP3 calls the bundled executable and does not reimplement its decryption algorithm.

- Version: 1.5.1 (`ncmdump -v`)
- Target: macOS arm64; executable: `ncmdump`
- The adjacent `libtag.2.dylib` (TagLib 2.3) is loaded via `@loader_path`. Keep the library beside the executable; it must not depend on a developer's Homebrew path.
- Source: https://github.com/taurusxin/ncmdump
- License: MIT (text below)
- TagLib source: `source/taglib-2.3.tar.gz`, SHA-256 `7349f6fd942418bc7009ebe743eb7c9d055f02921ec56fa436ec25007c47fd38`; LGPL-2.1/MPL notices and authors are included here.

## Update notes

A downloaded copy may carry `com.apple.quarantine`; macOS may terminate it before it can start. Clear the quarantine attribute on a verified copy before placing it in the app bundle:

```bash
xattr -c src/ToMP3/Assets/ncmdump/ncmdump
```

After updating, verify the executable and library are arm64, confirm the dependency uses `@loader_path/libtag.2.dylib`, and test with an authorized `.ncm` copy. The tool reports `[Done] 'source' -> 'output'` even though its exit code may be zero on failure, so the app requires that log entry and an existing output file before proceeding.

## Invocation

```bash
ncmdump <file> -o <output-directory>
```

## MIT License

```
MIT License

Copyright (c) [year] [fullname]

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
