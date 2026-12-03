# ncmdump

[ncmdump](https://github.com/taurusxin/ncmdump) is the upstream C++ decoder for NetEase Cloud Music `.ncm` files. ToMP3 calls the bundled executable and does not reimplement its decryption algorithm.

- Version: 1.5.1 (`ncmdump -v`)
- Target: macOS 12.0+ arm64 (`MACOSX_DEPLOYMENT_TARGET=12.0`); executable: `ncmdump`
- The adjacent `libtag.2.dylib` (TagLib 2.3) is built for macOS 12.0 arm64 and loaded via `@loader_path/libtag.2.dylib`. Keep the library beside the executable; it must not depend on a developer's Homebrew path.
- Source: https://github.com/taurusxin/ncmdump (tag `1.5.1`)
- License: MIT (text below)
- TagLib source: `source/taglib-2.3.tar.gz`, SHA-256 `7349f6fd942418bc7009ebe743eb7c9d055f02921ec56fa436ec25007c47fd38`; LGPL-2.1/MPL notices and authors are included here.

## Build for macOS 12 arm64

Rebuild both `libtag.2.dylib` and `ncmdump` with `CMAKE_OSX_DEPLOYMENT_TARGET=12.0` and `CMAKE_OSX_ARCHITECTURES=arm64`:

```bash
export MACOSX_DEPLOYMENT_TARGET=12.0
export SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
mkdir -p artifacts/ncmdump-build && cd artifacts/ncmdump-build
tar -xzf ../../src/ToMP3/Assets/ncmdump/source/taglib-2.3.tar.gz
curl -sSL -o ncmdump-1.5.1.tar.gz "https://github.com/taurusxin/ncmdump/archive/refs/tags/1.5.1.tar.gz"
tar -xzf ncmdump-1.5.1.tar.gz

cmake -S taglib-2.3 -B build-taglib -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0 -DCMAKE_OSX_SYSROOT="$SDKROOT" \
  -DCMAKE_INSTALL_PREFIX="$PWD/prefix" -DCMAKE_IGNORE_PREFIX_PATH="/opt/homebrew;/usr/local" \
  -DBUILD_SHARED_LIBS=ON -DBUILD_BINDINGS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF
cmake --build build-taglib -j8 && cmake --install build-taglib

cmake -S ncmdump-1.5.1 -B build-ncmdump -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0 -DCMAKE_OSX_SYSROOT="$SDKROOT" \
  -DCMAKE_PREFIX_PATH="$PWD/prefix" -DCMAKE_IGNORE_PREFIX_PATH="/opt/homebrew;/usr/local"
cmake --build build-ncmdump -j8

cp prefix/lib/libtag.2.3.0.dylib libtag.2.dylib
cp build-ncmdump/ncmdump ncmdump
strip -x libtag.2.dylib && strip ncmdump
install_name_tool -id "@loader_path/libtag.2.dylib" libtag.2.dylib
install_name_tool -change "$PWD/prefix/lib/libtag.2.dylib" "@loader_path/libtag.2.dylib" ncmdump
codesign --force --sign - libtag.2.dylib ncmdump
```

## Update notes

A downloaded copy may carry `com.apple.quarantine`; macOS may terminate it before it can start. Clear the quarantine attribute on a verified copy before placing it in the app bundle:

```bash
xattr -c src/ToMP3/Assets/ncmdump/ncmdump src/ToMP3/Assets/ncmdump/libtag.2.dylib
```

After updating, verify the executable and library are arm64 with `minos 12.0` (`vtool -show-build`), confirm the dependency uses `@loader_path/libtag.2.dylib` (`otool -L`), and test with an authorized `.ncm` copy. The tool reports `[Done] 'source' -> 'output'` even though its exit code may be zero on failure, so the app requires that log entry matching the full source path and an existing output file inside the task work directory before proceeding.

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
