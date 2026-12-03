#!/usr/bin/env bash
# 一键发布：构建 DMG（自定义安装界面）→ 生成 release notes → 打标签 → 上传 GitHub Release。
#
# 用法：
#   scripts/release.sh                     # 用当前版本号，构建 + 发布
#   scripts/release.sh --no-publish        # 只在本地产出 DMG 和 notes，不碰远端
#   scripts/release.sh --bump patch        # 先把版本号 +1（patch/minor/major），再发布
#   scripts/release.sh --notes-only        # 只重建 release notes
#
# 前置：git 工作区干净、gh 已登录（发布到 GitHub 时）；构建细节见 package-dmg.sh。
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="${APP_NAME:-ToMP3}"
PROJECT_FILE="${PROJECT_FILE:-src/$APP_NAME.xcodeproj/project.pbxproj}"
DIST="artifacts/dist"

PUBLISH=1
BUMP=""
NOTES_ONLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --no-publish) PUBLISH=0; shift ;;
    --notes-only) NOTES_ONLY=1; PUBLISH=0; shift ;;
    --bump) BUMP="${2:?--bump 需要 patch|minor|major}"; shift 2 ;;
    --bump=*) BUMP="${1#--bump=}"; shift ;;
    -h|--help) awk 'NR>1 && /^#/ { sub(/^# ?/, ""); print; next } NR>1 { exit }' "$0"; exit 0 ;;
    *) echo "未知选项：$1" >&2; exit 2 ;;
  esac
done

read_version() {
  grep -m1 'MARKETING_VERSION = ' "$PROJECT_FILE" \
    | sed 's/.*MARKETING_VERSION = \([0-9][0-9.]*\);.*/\1/'
}
read_build() {
  grep -m1 'CURRENT_PROJECT_VERSION = ' "$PROJECT_FILE" \
    | sed 's/.*CURRENT_PROJECT_VERSION = \([0-9]*\);.*/\1/'
}

# 把 pbxproj 里所有 MARKETING_VERSION / CURRENT_PROJECT_VERSION 一起改掉
write_versions() {
  local new_version="$1" new_build="$2"
  sed -i '' \
    -e "s/MARKETING_VERSION = [0-9][0-9.]*;/MARKETING_VERSION = $new_version;/g" \
    -e "s/CURRENT_PROJECT_VERSION = [0-9]*;/CURRENT_PROJECT_VERSION = $new_build;/g" \
    "$PROJECT_FILE"
}

bump_version() {
  local current="$1" part="$2"
  local major=0 minor=0 patch=0
  IFS=. read -r major minor patch <<< "$current"
  patch="${patch:-0}"
  case "$part" in
    major) major=$((major + 1)); minor=0; patch=0 ;;
    minor) minor=$((minor + 1)); patch=0 ;;
    patch) patch=$((patch + 1)) ;;
    *) echo "--bump 只支持 patch|minor|major" >&2; exit 2 ;;
  esac
  echo "$major.$minor.$patch"
}

VERSION=$(read_version)
[ -n "$VERSION" ] || { echo "读不到 MARKETING_VERSION（$PROJECT_FILE）" >&2; exit 1; }

if [ -n "$BUMP" ]; then
  NEW_VERSION=$(bump_version "$VERSION" "$BUMP")
  CURRENT_BUILD=$(read_build)
  CURRENT_BUILD=${CURRENT_BUILD:-0}
  NEW_BUILD=$((CURRENT_BUILD + 1))
  write_versions "$NEW_VERSION" "$NEW_BUILD"
  echo "版本 $VERSION → $NEW_VERSION（构建 $NEW_BUILD）"
  VERSION="$NEW_VERSION"
fi
BUILD_NUM=$(read_build)
TAG="v$VERSION"
NOTES="$DIST/release-notes-$TAG.md"
DMG="$DIST/$APP_NAME-macOS-$(uname -m).dmg"

# ── 生成 release notes ───────────────────────────────────────────────────────
write_notes() {
  mkdir -p "$DIST"
  local previous
  previous=$(git describe --tags --abbrev=0 "$TAG^" 2>/dev/null \
    || git describe --tags --abbrev=0 2>/dev/null || true)
  {
    echo "## $APP_NAME $VERSION"
    echo
    if [ -n "$previous" ]; then
      echo "自 $previous 以来的改动："
      echo
      git log --no-merges --pretty='- %s（%h）' "$previous"..HEAD 2>/dev/null || true
    else
      echo "- 首个发布版本"
    fi
    echo
    echo "## 安装"
    echo
    echo "1. 打开 \`$APP_NAME-$VERSION.dmg\`"
    echo "2. 把 $APP_NAME 拖到「应用程序」文件夹"
    echo
    echo "> 应用为 ad-hoc 签名、未公证。首次打开如被拦截，在「系统设置 → 隐私与安全性」中允许，"
    echo "> 或执行 \`xattr -dr com.apple.quarantine /Applications/$APP_NAME.app\`。"
    echo
    echo "## 校验"
    echo
    echo '```'
    echo "SHA-256（$APP_NAME-macOS-$(uname -m).dmg）"
    echo "$(shasum -a 256 "$DMG" 2>/dev/null | cut -d' ' -f1)"
    echo '```'
  } > "$NOTES"
  echo "   release notes：$NOTES"
}

if [ "$NOTES_ONLY" = 1 ]; then
  [ -f "$DMG" ] || { echo "找不到 $DMG，先跑一次完整发布" >&2; exit 1; }
  write_notes
  exit 0
fi

# ── 构建 DMG ────────────────────────────────────────────────────────────────
scripts/package-dmg.sh "$DMG"
write_notes

if [ "$PUBLISH" = 0 ]; then
  echo
  echo "已跳过发布。手动上传："
  echo "  git tag -a $TAG -m \"$APP_NAME $VERSION\" && git push origin master $TAG"
  echo "  gh release create $TAG \"$DMG\" --title \"$APP_NAME $VERSION\" --notes-file \"$NOTES\" --latest"
  exit 0
fi

# ── 发布 ────────────────────────────────────────────────────────────────────
if ! command -v gh >/dev/null 2>&1; then
  echo "未找到 gh（GitHub CLI），请先安装：brew install gh && gh auth login" >&2
  exit 1
fi

if [ -n "$(git status --porcelain)" ]; then
  echo "工作区有未提交改动，先提交再发布（或加 --no-publish 只产出本地文件）。" >&2
  git status --short >&2
  exit 1
fi

if ! git rev-parse "$TAG" >/dev/null 2>&1; then
  echo "==> 打标签 $TAG"
  git tag -a "$TAG" -m "$APP_NAME $VERSION"
elif [ "$(git rev-list -n1 "$TAG")" != "$(git rev-parse HEAD)" ]; then
  echo "标签 $TAG 已存在于其他提交上，拒绝覆盖。请提升版本号（--bump patch）后重试。" >&2
  exit 1
fi

echo "==> 推送 master 与 $TAG"
git push origin master
git push origin "$TAG"

echo "==> 创建/更新 GitHub Release $TAG"
if gh release view "$TAG" >/dev/null 2>&1; then
  gh release upload "$TAG" "$DMG" --clobber
  gh release edit "$TAG" --title "$APP_NAME $VERSION" --notes-file "$NOTES" --latest
else
  gh release create "$TAG" "$DMG" \
    --target master \
    --title "$APP_NAME $VERSION" \
    --notes-file "$NOTES" \
    --latest
fi

gh release view "$TAG"
