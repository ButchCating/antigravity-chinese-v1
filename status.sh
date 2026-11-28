#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
WORK_DIR="$SCRIPT_DIR/.work"
APP_BUNDLE="${ANTIGRAVITY_APP:-/Applications/Antigravity.app}"
export PATH="$HOME/.local/node/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
NODE_BIN="$(command -v node || true)"

APP_VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP_BUNDLE/Contents/Info.plist" 2>/dev/null || echo "unknown")"
echo "Antigravity 路径: $APP_BUNDLE"
echo "Antigravity 版本: v$APP_VERSION"
echo "Node.js: ${NODE_BIN:-未找到} ($(${NODE_BIN:-true} -v 2>/dev/null || true))"

CN_DIR="$WORK_DIR/Antigravity-Chinese-Localization-v$APP_VERSION"
if [[ -n "$NODE_BIN" && -f "$CN_DIR/localize.js" ]]; then
  echo ""
  echo "=== 客户端汉化状态 ==="
  (cd "$CN_DIR" && "$NODE_BIN" localize.js --check-status) || true
fi

METER_DIR="$WORK_DIR/antigravity-context-viewer"
if [[ -n "$NODE_BIN" && -f "$METER_DIR/cli.js" ]]; then
  echo ""
  echo "=== 右上角仪表盘状态 ==="
  (cd "$METER_DIR" && "$NODE_BIN" cli.js status) || true
fi
