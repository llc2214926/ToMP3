#!/usr/bin/env bash
# 把 macOS 应用构建并打包成带自定义安装界面的 DMG。
#
# 安装窗口样式（本脚本固化的「ToMP3 样式」）：
#   · 640×400 内容区，浅色渐变底 + 图标柔光
#   · 顶部标题 / 副标题，中部渐变箭头指向 Applications 软链
#   · 底部胶囊脚注，图标 128pt、网格 100pt
#   · 窗口 640×460（含 Finder 标题栏），无状态栏、无侧栏
#
# 用法：
#   scripts/package-dmg.sh [选项] [输出路径]
#
#   --no-build         复用已有 Release 产物，跳过 xcodebuild（只重打包时用）
#   -h, --help         显示帮助
#
# 换项目只改下面「项目配置」一段，或用同名环境变量覆盖，例如：
#   APP_NAME=MyApp PROJECT=MyApp.xcodeproj DMG_TITLE="安装 MyApp" scripts/package-dmg.sh
#
# 依赖：Xcode 命令行工具；Python 3（ds_store / mac_alias 会缓存到 scripts/.vendor，
#       只在首次运行时装一次，之后离线可用）。
set -euo pipefail

cd "$(dirname "$0")/.."

# ─── 项目配置 ────────────────────────────────────────────────────────────────
APP_NAME="${APP_NAME:-ToMP3}"
PROJECT="${PROJECT:-src/$APP_NAME.xcodeproj}"
SCHEME="${SCHEME:-$APP_NAME}"
ARCH="${ARCH:-$(uname -m)}"

# 卷名 = "<前缀> <版本>"，Finder 里挂载到 /Volumes/<卷名>
VOLUME_PREFIX="${VOLUME_PREFIX:-$APP_NAME}"

# 安装窗口文案；DMG_FOOTNOTE 用 "${VAR-默认}" 形式，显式传空串即可隐藏胶囊
DMG_TITLE="${DMG_TITLE:-安装 $APP_NAME}"
DMG_SUBTITLE="${DMG_SUBTITLE:-把左边的应用拖到右边的「应用程序」文件夹}"
DMG_FOOTNOTE="${DMG_FOOTNOTE-已内置 ncmdump · Unlock Music · FFmpeg，无需另装转换工具}"

# Finder 窗口布局（内容区 640×400）
ICON_SIZE=128
ICON_X_APP=170
ICON_X_TARGET=470
ICON_Y=196
WINDOW_BOUNDS='{{200, 160}, {640, 460}}'
# ─────────────────────────────────────────────────────────────────────────────

BUILD=1
OUTPUT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --no-build) BUILD=0; shift ;;
    -h|--help) awk 'NR>1 && /^#/ { sub(/^# ?/, ""); print; next } NR>1 { exit }' "$0"; exit 0 ;;
    -*) echo "未知选项：$1" >&2; exit 2 ;;
    *) OUTPUT="$1"; shift ;;
  esac
done

DERIVED="$PWD/artifacts/DerivedData"
APP="$DERIVED/Build/Products/Release/$APP_NAME.app"

WORK="$(mktemp -d /tmp/dmg-build.XXXXXX)"
MOUNT=""
STAGE="$WORK/stage"
RW_DMG="$WORK/package-rw.dmg"
mkdir -p "$STAGE"

cleanup() {
  if [ -n "$MOUNT" ]; then hdiutil detach "$MOUNT" >/dev/null 2>&1 || true; fi
  rm -rf "$WORK"
}
trap cleanup EXIT

if [ "$BUILD" = 1 ]; then
  echo "==> 1/5 构建 Release"
  xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
    -destination 'platform=macOS' -derivedDataPath "$DERIVED" \
    OTHER_SWIFT_FLAGS='$(inherited) -disable-sandbox' build >"$WORK/build.log" 2>&1 || {
      tail -n 30 "$WORK/build.log"; echo "构建失败"; exit 1; }
else
  echo "==> 1/5 跳过构建（--no-build）"
fi
[ -d "$APP" ] || { echo "找不到 $APP，请先去掉 --no-build 构建一次" >&2; exit 1; }

VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")
BUILD_NUM=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist")
VOLUME_NAME="$VOLUME_PREFIX $VERSION"
[ -n "$OUTPUT" ] || OUTPUT="artifacts/dist/$APP_NAME-macOS-$ARCH.dmg"
mkdir -p "$(dirname "$OUTPUT")"
echo "    $APP_NAME $VERSION ($BUILD_NUM) · $ARCH"

echo "==> 2/5 生成安装背景图"
BG_DIR="$WORK/background"
swiftc -disable-sandbox -target "$ARCH-apple-macos12.0" \
  -o "$WORK/dmg-background" scripts/dmg-background.swift
"$WORK/dmg-background" "$BG_DIR" "$DMG_TITLE" "$DMG_SUBTITLE" "$DMG_FOOTNOTE" >/dev/null
tiffutil -cathidpicheck "$BG_DIR/background-1x.png" "$BG_DIR/background-2x.png" \
  -out "$BG_DIR/background.tiff" >/dev/null

echo "==> 3/5 组装内容"
ditto "$APP" "$STAGE/$APP_NAME.app"
ln -s /Applications "$STAGE/Applications"
# 背景图藏进 app 包：卷根只剩 .app 和 Applications 两项，图标视图内容恰好一屏，
# 无论系统是否显示隐藏项都不会出现可滚动区域（滚动会让背景图错位）。
# 代价是不再设置自定义卷图标（.VolumeIcon.icns 必须在卷根，会多占一个图标位）。
BG_IN_BUNDLE="$STAGE/$APP_NAME.app/Contents/Resources/dmg-background.tiff"
cp "$BG_DIR/background.tiff" "$BG_IN_BUNDLE"
# 往 bundle 里加了资源，ad-hoc 签名需要重签，否则 Gatekeeper 会判定签名损坏
codesign --force --deep --sign - "$STAGE/$APP_NAME.app" >/dev/null 2>&1 || true

echo "==> 4/5 写入安装窗口布局"
# 依赖缓存到 scripts/.vendor，只为当前 Python 大版本装一次
VENDOR="$PWD/scripts/.vendor/pylibs"
have_deps() { PYTHONPATH="$VENDOR" python3 -c 'import ds_store, mac_alias' >/dev/null 2>&1; }
if ! have_deps; then
  echo "    安装 ds_store 到 scripts/.vendor（仅首次）..."
  python3 -m pip install --quiet --target "$VENDOR" ds_store >/dev/null 2>&1 || {
    echo "无法安装 ds_store（需要网络，或用 --user 手动装）。" >&2
    echo "  手动：python3 -m pip install --user ds_store" >&2
    exit 1; }
  have_deps || { echo "ds_store 安装后仍无法导入" >&2; exit 1; }
fi

# 必须挂到默认的 /Volumes/<卷名>，.DS_Store 里的背景图别名才会存成卷内相对路径
# （ToMP3.app/Contents/Resources/dmg-background.tiff），换台机器挂载也能解析。
if [ -e "/Volumes/$VOLUME_NAME" ]; then
  echo "已存在 /Volumes/${VOLUME_NAME}，请先推出该卷后重试" >&2
  exit 1
fi
hdiutil create -srcFolder "$STAGE" -volname "$VOLUME_NAME" -fs HFS+ \
  -format UDRW -ov "$RW_DMG" >/dev/null
MOUNT=$(hdiutil attach "$RW_DMG" -nobrowse -readwrite | tail -n 1 | awk -F'\t' '{print $NF}')
[ "$MOUNT" = "/Volumes/$VOLUME_NAME" ] || {
  echo "挂载点异常：${MOUNT:-（空）}" >&2; exit 1; }

# DS_Store 里的图标坐标与背景图坐标一一对应：图标中心 (x, y)，y 从内容区顶部算起。
PYTHONPATH="$VENDOR" python3 - "$MOUNT" "$APP_NAME" "$ICON_SIZE" \
  "$ICON_X_APP" "$ICON_X_TARGET" "$ICON_Y" "$WINDOW_BOUNDS" <<'PY'
import os
import sys

from ds_store import DSStore
from mac_alias import Alias

(mount, app_name, icon_size,
 icon_x_app, icon_x_target, icon_y, window_bounds) = sys.argv[1:8]

store_path = os.path.join(mount, '.DS_Store')
if os.path.exists(store_path):
    os.remove(store_path)

alias = Alias.for_file(os.path.join(
    mount, f'{app_name}.app', 'Contents', 'Resources', 'dmg-background.tiff')).to_bytes()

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
    'iconSize': float(icon_size),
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
    'WindowBounds': window_bounds,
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
    d[f'{app_name}.app']['Iloc'] = (int(icon_x_app), int(icon_y))
    d['Applications']['Iloc'] = (int(icon_x_target), int(icon_y))

print(f'    .DS_Store 已写入（{app_name}.app / Applications 图标定位完成）')
PY

sync
hdiutil detach "$MOUNT" >/dev/null
MOUNT=""

echo "==> 5/5 压缩为只读 DMG"
rm -f "$OUTPUT"
hdiutil convert "$RW_DMG" -format UDZO -imagekey zlib-level=9 -o "$OUTPUT" >/dev/null
hdiutil verify "$OUTPUT" >/dev/null

echo
echo "完成：$OUTPUT"
echo "  版本 $APP_NAME $VERSION ($BUILD_NUM) · 体积 $(du -h "$OUTPUT" | cut -f1)"
echo "  SHA-256 $(shasum -a 256 "$OUTPUT" | cut -d' ' -f1)"
