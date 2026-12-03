#!/usr/bin/env bash
# 构建 ToMP3.app 并打包成带自定义安装界面的 DMG。
#
# 用法：scripts/package-dmg.sh [输出路径]
#   默认输出：artifacts/dist/ToMP3-macOS-arm64.dmg
#
# 依赖：Xcode 命令行工具；Python 3（缺少 ds_store / mac_alias 时会自动装到临时目录）。
set -euo pipefail

cd "$(dirname "$0")/.."

OUTPUT="${1:-artifacts/dist/ToMP3-macOS-arm64.dmg}"
DERIVED="$PWD/artifacts/DerivedData"
APP="$DERIVED/Build/Products/Release/ToMP3.app"

WORK="$(mktemp -d /tmp/tomp3-dmg.XXXXXX)"
MOUNT=""
STAGE="$WORK/stage"
RW_DMG="$WORK/tomp3-rw.dmg"
mkdir -p "$STAGE" "$(dirname "$OUTPUT")"

cleanup() {
  if [ -n "$MOUNT" ]; then hdiutil detach "$MOUNT" >/dev/null 2>&1 || true; fi
  rm -rf "$WORK"
}
trap cleanup EXIT

echo "==> 1/5 构建 Release"
xcodebuild -project src/ToMP3.xcodeproj -scheme ToMP3 -configuration Release \
  -destination 'platform=macOS' -derivedDataPath "$DERIVED" \
  OTHER_SWIFT_FLAGS='$(inherited) -disable-sandbox' build >"$WORK/build.log" 2>&1 || {
    tail -n 30 "$WORK/build.log"; echo "构建失败"; exit 1; }
[ -d "$APP" ] || { echo "找不到 $APP"; exit 1; }

VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")
BUILD=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist")
VOLUME_NAME="ToMP3 $VERSION"
echo "    ToMP3 $VERSION ($BUILD)"

echo "==> 2/5 生成安装背景图"
BG_DIR="$WORK/background"
swiftc -disable-sandbox -target arm64-apple-macos12.0 \
  -o "$WORK/dmg-background" scripts/dmg-background.swift
"$WORK/dmg-background" "$BG_DIR" >/dev/null
tiffutil -cathidpicheck "$BG_DIR/background-1x.png" "$BG_DIR/background-2x.png" \
  -out "$BG_DIR/background.tiff" >/dev/null

echo "==> 3/5 组装内容"
ditto "$APP" "$STAGE/ToMP3.app"
ln -s /Applications "$STAGE/Applications"
mkdir -p "$STAGE/.background"
cp "$BG_DIR/background.tiff" "$STAGE/.background/background.tiff"
cp src/ToMP3/Assets/icon.icns "$STAGE/.VolumeIcon.icns"
SetFile -a V "$STAGE/.VolumeIcon.icns"
SetFile -a V "$STAGE/.background"
SetFile -a C "$STAGE"

echo "==> 4/5 写入安装窗口布局"
if ! PYTHONPATH="$WORK/pylibs" python3 -c 'import ds_store, mac_alias' >/dev/null 2>&1; then
  echo "    安装 ds_store 到临时目录..."
  python3 -m pip install --quiet --target "$WORK/pylibs" ds_store >/dev/null 2>&1 || {
    echo "缺少 ds_store 且无法安装（需要网络）：python3 -m pip install --user ds_store" >&2
    exit 1
  }
fi

# 必须挂到默认的 /Volumes/<卷名>，这样 .DS_Store 里的背景图别名才会记录成
# 卷内相对路径（/.background/background.tiff），换台机器挂载也能解析。
if [ -e "/Volumes/$VOLUME_NAME" ]; then
  echo "已存在 /Volumes/${VOLUME_NAME}，请先推出该卷后重试" >&2
  exit 1
fi
hdiutil create -srcFolder "$STAGE" -volname "$VOLUME_NAME" -fs HFS+ \
  -format UDRW -ov "$RW_DMG" >/dev/null
MOUNT=$(hdiutil attach "$RW_DMG" -nobrowse -readwrite | tail -n 1 | awk -F'\t' '{print $NF}')
[ "$MOUNT" = "/Volumes/$VOLUME_NAME" ] || {
  echo "挂载点异常：${MOUNT}" >&2; exit 1; }

# DS_Store 里的图标坐标与背景图坐标一一对应：图标中心 (x, y)，y 从内容区顶部算起。
PYTHONPATH="$WORK/pylibs" python3 - "$MOUNT" <<'PY'
import os
import sys

from ds_store import DSStore
from mac_alias import Alias

mount = sys.argv[1]
store_path = os.path.join(mount, '.DS_Store')
if os.path.exists(store_path):
    os.remove(store_path)

alias = Alias.for_file(os.path.join(mount, '.background', 'background.tiff')).to_bytes()

icvp = {
    'viewOptionsVersion': 1,
    'backgroundType': 2,
    'backgroundImageAlias': alias,
    # Finder 只有在背景色三个分量齐全时才会按 backgroundType=2 绘制图片，
    # 缺这三项会静默回落到纯色背景（窗口一片空白）。
    'backgroundColorRed': 1.0,
    'backgroundColorGreen': 1.0,
    'backgroundColorBlue': 1.0,
    'gridSpacing': 100.0,
    'iconSize': 128.0,
    'textSize': 13.0,
    'labelOnBottom': True,
    'showItemInfo': False,
    'showIconPreview': True,
    'arrangeBy': 'none',
    'gridOffsetX': 0.0,
    'gridOffsetY': 0.0,
    'scrollPositionX': 0.0,
    'scrollPositionY': 0.0,
}
bwsp = {
    'WindowBounds': '{{200, 160}, {640, 460}}',
    'ContainerShowSidebar': False,
    'ShowSidebar': False,
    'ShowStatusBar': False,
    'ShowTabView': False,
    'ShowToolbar': False,
    'ShowPathbar': False,
    'PreviewPaneVisibility': False,
    'SidebarWidth': 0,
}

with DSStore.open(store_path, 'w+') as d:
    d['.']['bwsp'] = bwsp
    d['.']['icvp'] = icvp
    d['ToMP3.app']['Iloc'] = (170, 196)
    d['Applications']['Iloc'] = (470, 196)

print('    .DS_Store 已写入，背景图别名指向 .background/background.tiff')
PY

sync
hdiutil detach "$MOUNT" >/dev/null

echo "==> 5/5 压缩为只读 DMG"
rm -f "$OUTPUT"
hdiutil convert "$RW_DMG" -format UDZO -imagekey zlib-level=9 -o "$OUTPUT" >/dev/null
hdiutil verify "$OUTPUT" >/dev/null

echo
echo "完成：$OUTPUT"
echo "  版本 ToMP3 $VERSION ($BUILD) · 体积 $(du -h "$OUTPUT" | cut -f1)"
echo "  SHA-256 $(shasum -a 256 "$OUTPUT" | cut -d' ' -f1)"
