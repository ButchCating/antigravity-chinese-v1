#!/usr/bin/env bash
set -euo pipefail

# 一键还原 Antigravity 仪表盘或官方英文原版

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
WORK_DIR="$SCRIPT_DIR/.work"
APP_BUNDLE="${ANTIGRAVITY_APP:-/Applications/Antigravity.app}"
ASAR_PATH="$APP_BUNDLE/Contents/Resources/app.asar"
BACKUP_PATH="$APP_BUNDLE/Contents/Resources/app.asar.bak"
export PATH="$HOME/.local/node/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
NODE_BIN="$(command -v node || true)"

MODE="all"
if [[ "${1:-}" == "--meter-only" ]]; then
  MODE="meter"
elif [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  cat <<'EOF'
用法: ./restore.sh [--meter-only]

默认（无参数）: 还原到官方英文原版（同时移除仪表盘与汉化）
--meter-only:   仅卸载右上角仪表盘，保留客户端中文汉化
EOF
  exit 0
fi

if pgrep -xi 'antigravity|language_server' >/dev/null 2>&1; then
  echo "[ERROR] 请先按 Cmd + Q 完全退出 Antigravity 后再运行还原脚本。" >&2
  exit 1
fi

METER_DIR="$WORK_DIR/antigravity-context-viewer"
if [[ -n "$NODE_BIN" && -f "$METER_DIR/cli.js" ]]; then
  echo "[INFO] 正在还原右上角仪表盘注入..."
  (cd "$METER_DIR" && "$NODE_BIN" cli.js restore) || true
fi

if [[ "$MODE" == "all" ]]; then
  if [[ -f "$BACKUP_PATH" ]]; then
    echo "[INFO] 正在从 $BACKUP_PATH 还原官方原版 app.asar..."
    cp "$BACKUP_PATH" "$ASAR_PATH"
    echo "[OK] 已还原为官方原版 app.asar。"
  else
    echo "[WARN] 未找到 $BACKUP_PATH。如需彻底恢复官方原版与官方签名，请重新下载官方安装包覆盖安装。"
  fi
else
  echo "[OK] 已尝试仅还原右上角仪表盘。"
fi
