#!/bin/sh
# Freefall 简体中文社区版（macOS / Apple Silicon）：校验、更新、构建并安装。
#
#   ./scripts/update-zh.sh                  拉取本仓库更新，校验、构建并安装到 /Applications
#   ./scripts/update-zh.sh --local          不拉取，直接用当前工作区校验、构建并安装
#   ./scripts/update-zh.sh --check          只校验译文表、源码漏翻与回归样本，不构建
#   ./scripts/update-zh.sh --no-install     校验并构建，但不替换 /Applications/Freefall.app
#   ./scripts/update-zh.sh --merge-upstream 先预演并合并官方上游 main，再校验、构建、安装
#   ./scripts/update-zh.sh --restore        用最近一次备份还原 /Applications/Freefall.app
#
# 构建产出 app/build/Freefall.app；安装前会备份现有应用到
# ~/Library/Application Support/Freefall/ChineseBackups/，失败不替换。
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

APP="app/build/Freefall.app"
DEST="/Applications/Freefall.app"
BACKUP_DIR="$HOME/Library/Application Support/Freefall/ChineseBackups"

info() { printf '\n==> %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

check() {
  info "校验译文表与源码一致性"
  python3 app/scripts/l10n-zh-Hans/build_strings.py --check
  python3 app/scripts/l10n-zh-Hans/audit.py .
  plutil -lint app/Resources/zh-Hans.lproj/Localizable.strings \
             app/Resources/zh-Hans.lproj/InfoPlist.strings >/dev/null
  if command -v swiftc >/dev/null 2>&1; then
    info "编译并运行回归样本（Localized.swift）"
    T=$(mktemp -d "${TMPDIR:-/tmp}/freefall-probe.XXXXXX")
    trap 'rm -rf "$T"' EXIT
    mkdir -p "$T/probe.app/Contents/MacOS" "$T/probe.app/Contents/Resources"
    cp -R app/Resources/zh-Hans.lproj "$T/probe.app/Contents/Resources/"
    swiftc -O app/scripts/l10n-zh-Hans/probe/main.swift app/Sources/FreefallCore/Localized.swift \
      -o "$T/probe.app/Contents/MacOS/probe" || die "回归样本编译失败"
    out=$("$T/probe.app/Contents/MacOS/probe")
    printf '%s\n' "$out" | tail -1
    printf '%s\n' "$out" | grep -q ', 0 failed' || die "回归样本有失败项"
  else
    echo "提示：未找到 swiftc，跳过回归样本（构建前请安装 Xcode 命令行工具：xcode-select --install）"
  fi
}

merge_upstream() {
  git diff --quiet && git diff --cached --quiet || die "工作区有未提交的改动，请先提交或暂存"
  git remote get-url upstream >/dev/null 2>&1 \
    || git remote add upstream https://github.com/walidboulanouar/freefall.git
  info "拉取官方上游 upstream/main"
  git fetch upstream main
  if git merge-base --is-ancestor upstream/main HEAD; then
    echo "当前分支已包含上游最新提交。"
    return 0
  fi
  info "预演合并（不改动工作区）"
  if ! preview=$(git merge-tree --write-tree HEAD upstream/main 2>&1); then
    printf '%s\n' "$preview" >&2
    die "与上游存在冲突，工作区未改动。请手工执行 git merge upstream/main 解决并提交后再运行 --local。"
  fi
  info "合并上游（可能带来新的英文文案，随后 audit 会报出）"
  git merge --no-edit upstream/main
}

pull_update() {
  git diff --quiet && git diff --cached --quiet || die "工作区有未提交的改动，请先提交或暂存"
  branch=$(git symbolic-ref --short HEAD 2>/dev/null || true)
  [ -n "$branch" ] || die "当前处于 detached HEAD，请切回分支（如 main）"
  info "拉取 origin/$branch"
  git fetch origin "$branch" || die "无法拉取 origin/$branch"
  if git merge-base --is-ancestor "origin/$branch" HEAD; then
    echo "已是最新。"
    return 0
  fi
  git merge --ff-only "origin/$branch" || die "本地与 origin/$branch 分叉，请手工处理后再运行 --local"
}

build() {
  [ "$(uname -s)" = Darwin ] || die "仅支持 macOS"
  [ "$(uname -m)" = arm64 ] || die "仅支持 Apple Silicon（arm64）"
  info "构建 Freefall.app（make app；使用本机稳定签名身份，重建后保留系统权限）"
  make app
}

quit_app() {
  if pgrep -x Freefall >/dev/null 2>&1; then
    info "请求 Freefall 正常退出"
    osascript -e 'tell application "Freefall" to quit' >/dev/null 2>&1 || true
    i=0
    while pgrep -x Freefall >/dev/null 2>&1 && [ "$i" -lt 10 ]; do sleep 1; i=$((i + 1)); done
    if pgrep -x Freefall >/dev/null 2>&1; then
      die "Freefall 仍在运行。请先从菜单栏退出，再重新运行本脚本。"
    fi
  fi
}

verify() {
  [ -d "$APP" ] || die "没有找到构建产物 $APP"
  [ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist" 2>/dev/null || true)" = "ai.freefall.app" ] \
    || die "构建产物的 bundle id 不是 ai.freefall.app"
  codesign --verify --strict "$APP" || die "构建产物签名校验失败"
  for f in Localizable.strings InfoPlist.strings; do
    cmp -s "app/Resources/zh-Hans.lproj/$f" "$APP/Contents/Resources/zh-Hans.lproj/$f" \
      || die "构建产物里的中文资源与源码不一致：$f"
  done
  echo "校验通过：$APP"
}

backup() {
  mkdir -p "$BACKUP_DIR"
  stamp=$(date +%Y%m%d-%H%M%S)
  bk="$BACKUP_DIR/Freefall-$stamp.app"
  info "备份现有应用到 $bk"
  ditto "$DEST" "$bk"
  echo "$bk"
}

install_app() {
  verify
  [ -w "$(dirname "$DEST")" ] || die "/Applications 不可写，无法替换；请确认当前用户有管理员权限"
  quit_app
  if [ -d "$DEST" ]; then backup >/dev/null; fi
  STAGE=$(mktemp -d /Applications/.Freefall.zh.XXXXXX) || die "无法在 /Applications 创建暂存目录"
  ditto "$APP" "$STAGE/Freefall.app" || { rm -rf "$STAGE"; die "拷贝到 /Applications 失败"; }
  rm -rf "$DEST"
  mv "$STAGE/Freefall.app" "$DEST" || { rm -rf "$STAGE"; die "替换 $DEST 失败"; }
  rmdir "$STAGE" 2>/dev/null || true
  xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true
  info "已安装中文版到 $DEST"
  open "$DEST"
}

restore_app() {
  latest=$(ls -dt "$BACKUP_DIR"/Freefall-*.app 2>/dev/null | head -n 1 || true)
  [ -n "$latest" ] || die "没有找到备份（$BACKUP_DIR）"
  [ -w "$(dirname "$DEST")" ] || die "/Applications 不可写"
  quit_app
  info "用备份还原：$latest"
  STAGE=$(mktemp -d /Applications/.Freefall.restore.XXXXXX) || die "无法创建暂存目录"
  ditto "$latest/Freefall.app" "$STAGE/Freefall.app" || { rm -rf "$STAGE"; die "读取备份失败"; }
  rm -rf "$DEST"
  mv "$STAGE/Freefall.app" "$DEST"
  rmdir "$STAGE" 2>/dev/null || true
  open "$DEST"
}

MODE=${1:-update}
case "$MODE" in
  -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
  update)
    pull_update
    check
    build
    install_app
    ;;
  --local)
    check
    build
    install_app
    ;;
  --check)
    check
    ;;
  --no-install)
    pull_update
    check
    build
    verify
    ;;
  --merge-upstream)
    merge_upstream
    check
    build
    install_app
    ;;
  --restore)
    restore_app
    ;;
  *) die "未知参数：$MODE（--help 查看用法）" ;;
esac
