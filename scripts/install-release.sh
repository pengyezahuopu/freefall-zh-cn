#!/bin/sh
# 安装 Freefall 简体中文社区版的预编译 DMG 到 /Applications（macOS 14+，Apple Silicon）。
#
#   curl -fsSL https://raw.githubusercontent.com/pengyezahuopu/freefall-zh-cn/main/scripts/install-release.sh | sh
#   ./scripts/install-release.sh --version v0.4.0-zh.1     # 指定版本
#   ./scripts/install-release.sh --no-open                 # 装完不自动打开
#
# 只从本仓库的 GitHub Releases 下载，校验 SHA256SUMS 通过后才安装；会先备份现有
# /Applications/Freefall.app 到 ~/Library/Application Support/Freefall/ChineseBackups/。
set -eu
REPO="pengyezahuopu/freefall-zh-cn"
VERSION=""
OPEN_AFTER=1
DEST="/Applications/Freefall.app"
BACKUP_DIR="$HOME/Library/Application Support/Freefall/ChineseBackups"

info() { printf '\n==> %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --version) [ $# -ge 2 ] || die "--version 需要一个值"; VERSION=$2; shift 2 ;;
    --no-open) OPEN_AFTER=0; shift ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
done

[ "$(uname -s)" = Darwin ] || die "仅支持 macOS"
[ "$(uname -m)" = arm64 ] || die "仅支持 Apple Silicon（arm64）"
ver=$(sw_vers -productVersion 2>/dev/null || echo 0)
[ "${ver%%.*}" -ge 14 ] 2>/dev/null || die "需要 macOS 14 或更新版本（当前 $ver）"
[ -w "$(dirname "$DEST")" ] || die "/Applications 不可写，请确认当前用户有管理员权限"

if [ -n "$VERSION" ]; then
  BASE="https://github.com/$REPO/releases/download/$VERSION"
else
  BASE="https://github.com/$REPO/releases/latest/download"
fi

TMP=$(mktemp -d "${TMPDIR:-/tmp}/freefall-zh-install.XXXXXX") || die "无法创建临时目录"
MNT=""
cleanup() {
  [ -z "$MNT" ] || hdiutil detach -quiet "$MNT" >/dev/null 2>&1 || hdiutil detach -force -quiet "$MNT" >/dev/null 2>&1 || true
  rm -rf "$TMP"
}
trap cleanup EXIT

info "读取发布校验文件：$BASE/SHA256SUMS"
curl -fsSL --proto '=https' --proto-redir '=https' "$BASE/SHA256SUMS" -o "$TMP/SHA256SUMS" \
  || die "下载 SHA256SUMS 失败（检查版本号或网络）"
NAME=$(awk '/\.dmg$/ { sub(/^\*/, "", $2); print $2; exit }' "$TMP/SHA256SUMS")
[ -n "$NAME" ] || die "SHA256SUMS 中没有 dmg 文件"
expected=$(awk -v n="$NAME" '{ f = $2; sub(/^\*/, "", f); if (f == n) { print tolower($1); exit } }' "$TMP/SHA256SUMS")
[ "${#expected}" -eq 64 ] || die "SHA256SUMS 中 $NAME 的校验值格式不对"

info "下载 $NAME"
curl -fsSL --proto '=https' --proto-redir '=https' "$BASE/$NAME" -o "$TMP/$NAME" || die "下载 $NAME 失败"
actual=$(shasum -a 256 "$TMP/$NAME" | awk '{ print $1 }')
[ "$actual" = "$expected" ] || die "SHA-256 校验失败（期望 $expected，实际 $actual），未安装任何内容"
echo "Checksum OK ($NAME)"

MNT="$TMP/mnt"
mkdir -p "$MNT"
hdiutil attach -nobrowse -readonly -noautoopen -quiet -mountpoint "$MNT" "$TMP/$NAME" || die "无法挂载 $NAME"
[ -d "$MNT/Freefall.app" ] || die "$NAME 里没有 Freefall.app"
[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$MNT/Freefall.app/Contents/Info.plist" 2>/dev/null || true)" = "ai.freefall.app" ] \
  || die "$NAME 里的 App 不是 Freefall"

if pgrep -x Freefall >/dev/null 2>&1; then
  info "请求 Freefall 正常退出"
  osascript -e 'tell application "Freefall" to quit' >/dev/null 2>&1 || true
  i=0
  while pgrep -x Freefall >/dev/null 2>&1 && [ "$i" -lt 10 ]; do sleep 1; i=$((i + 1)); done
  pgrep -x Freefall >/dev/null 2>&1 && die "Freefall 仍在运行。请先从菜单栏退出，再重新运行。"
fi

if [ -d "$DEST" ]; then
  mkdir -p "$BACKUP_DIR"
  bk="$BACKUP_DIR/Freefall-$(date +%Y%m%d-%H%M%S).app"
  info "备份现有应用到 $bk"
  ditto "$DEST" "$bk" || die "备份现有应用失败，未改动 $DEST"
fi

STAGE=$(mktemp -d /Applications/.Freefall.zh.XXXXXX) || die "无法在 /Applications 创建暂存目录"
ditto "$MNT/Freefall.app" "$STAGE/Freefall.app" || { rm -rf "$STAGE"; die "拷贝 App 失败"; }
hdiutil detach -quiet "$MNT" >/dev/null 2>&1 || true
MNT=""
rm -rf "$DEST"
mv "$STAGE/Freefall.app" "$DEST" || { rm -rf "$STAGE"; die "替换 $DEST 失败"; }
rmdir "$STAGE" 2>/dev/null || true
xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true
info "已安装中文版到 $DEST"
if [ "$OPEN_AFTER" = 1 ]; then open "$DEST"; fi
echo "想换回原版：用 make app 构建过官方源码的话运行 ./scripts/update-zh.sh --restore，或用官方 DMG 重装。"
