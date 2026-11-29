#!/usr/bin/env bash
set -euo pipefail

# Antigravity macOS 一键中文 + 右上角中文仪表盘安装器
# 组合：
#   1. antigravity-cn-community/Antigravity-Chinese-Localization（同版本客户端深度汉化）
#   2. elviscjn-cjn/antigravity-context-viewer（右上角上下文与 Token 仪表盘，面板设为简体中文）

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
WORK_DIR="$SCRIPT_DIR/.work"
APP_BUNDLE="${ANTIGRAVITY_APP:-/Applications/Antigravity.app}"
ASAR_PATH="$APP_BUNDLE/Contents/Resources/app.asar"
CN_REPO="antigravity-cn-community/Antigravity-Chinese-Localization"
METER_REPO_URL="https://github.com/elviscjn-cjn/antigravity-context-viewer.git"

INSTALL_CHINESE=1
INSTALL_METER=1
AUTO_RESIGN=0
ASSUME_YES=0

usage() {
  cat <<'EOF'
用法: ./install.sh [选项]

选项:
  --chinese-only    仅安装客户端简体中文汉化，不安装右上角仪表盘
  --meter-only      仅安装右上角上下文仪表盘（面板设为简体中文），不改动客户端汉化
  --resign          安装完成后自动执行 xattr -cr 与本地 ad-hoc 重签名
  -y, --yes         跳过确认提示直接执行
  -h, --help        显示此帮助信息

环境变量:
  ANTIGRAVITY_APP   自定义 Antigravity.app 路径（默认 /Applications/Antigravity.app）
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --chinese-only) INSTALL_METER=0; shift ;;
    --meter-only)   INSTALL_CHINESE=0; shift ;;
    --resign)       AUTO_RESIGN=1; shift ;;
    -y|--yes)       ASSUME_YES=1; shift ;;
    -h|--help)      usage; exit 0 ;;
    *)              echo "未知参数: $1"; usage; exit 1 ;;
  esac
done

info()  { printf '\033[1;34m[INFO]\033[0m %s\n' "$*"; }
ok()    { printf '\033[1;32m[OK]\033[0m %s\n' "$*"; }
warn()  { printf '\033[1;33m[WARN]\033[0m %s\n' "$*"; }
err()   { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; }

if [[ "$(uname -s)" != "Darwin" ]]; then
  err "此脚本面向 macOS 设计。"
  exit 1
fi

# 1. 查找可用的 Node.js (>= 22.4，仪表盘要求；仅汉化要求 >= 18.18)
export PATH="$HOME/.local/node/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
NODE_BIN="$(command -v node || true)"
if [[ -z "$NODE_BIN" ]]; then
  err "未找到 Node.js，请先安装 Node.js >= 22.4。"
  exit 1
fi
NODE_VER="$("$NODE_BIN" -v)"
info "检测到 Node.js: $NODE_VER ($NODE_BIN)"

if [[ ! -f "$ASAR_PATH" ]]; then
  err "未找到 Antigravity 客户端: $ASAR_PATH"
  exit 1
fi

# 2. 读取已安装的 Antigravity 版本
APP_VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP_BUNDLE/Contents/Info.plist" 2>/dev/null || true)"
if [[ -z "$APP_VERSION" ]]; then
  err "无法读取 $APP_BUNDLE 的版本号。"
  exit 1
fi
info "检测到 Antigravity 版本: v$APP_VERSION ($APP_BUNDLE)"

# 3. 检查是否正在运行
if pgrep -xi 'antigravity|language_server' >/dev/null 2>&1; then
  warn "检测到 Antigravity 正在运行。请先按 Cmd + Q 完全退出 Antigravity 再执行安装。"
  if [[ "$ASSUME_YES" -ne 1 ]]; then
    read -r -p "退出后按回车继续，或按 Ctrl+C 取消..." _
  fi
  if pgrep -xi 'antigravity|language_server' >/dev/null 2>&1; then
    err "Antigravity 仍在运行，已中止安装以避免损坏会话或文件占用。"
    exit 1
  fi
fi

# 4. 预检 macOS 「App 管理」写入权限
TEST_PROBE="$APP_BUNDLE/Contents/Resources/.ag_cn_write_test.$$"
if ! touch "$TEST_PROBE" 2>/dev/null; then
  err "无法写入 $APP_BUNDLE/Contents/Resources（大概率被 macOS「App 管理」权限拦截）。"
  echo "请打开：系统设置 → 隐私与安全性 → App 管理 → 允许「终端（Terminal）」，重启终端后再运行 ./install.sh"
  exit 1
fi
rm -f "$TEST_PROBE"

mkdir -p "$WORK_DIR"

# 5. 安装客户端简体中文汉化 (Antigravity-Chinese-Localization)
if [[ "$INSTALL_CHINESE" -eq 1 ]]; then
  CN_DIR="$WORK_DIR/Antigravity-Chinese-Localization-v$APP_VERSION"
  mkdir -p "$CN_DIR"

  BASE_URL="https://github.com/$CN_REPO/releases/download/v$APP_VERSION"
  info "正在获取与 v$APP_VERSION 匹配的汉化工具包 (default.zip)..."

  if ! curl -fL --retry 8 --retry-delay 2 -C - -o "$CN_DIR/SHA256SUMS.txt" "$BASE_URL/SHA256SUMS.txt"; then
    err "未找到 v$APP_VERSION 对应的汉化 Release ($BASE_URL)。请先前往 https://github.com/$CN_REPO/releases 确认是否已发布该版本。"
    exit 1
  fi
  curl -fL --retry 8 --retry-delay 2 -C - -o "$CN_DIR/default.zip" "$BASE_URL/default.zip"

  EXPECTED_SHA="$(awk '$2 == "default.zip" { print $1 }' "$CN_DIR/SHA256SUMS.txt")"
  ACTUAL_SHA="$(shasum -a 256 "$CN_DIR/default.zip" | awk '{ print $1 }')"
  if [[ -n "$EXPECTED_SHA" && "$EXPECTED_SHA" != "$ACTUAL_SHA" ]]; then
    err "default.zip SHA-256 校验不匹配！期望: $EXPECTED_SHA，实际: $ACTUAL_SHA"
    rm -f "$CN_DIR/default.zip"
    exit 1
  fi
  ok "default.zip SHA-256 校验通过"

  unzip -qo "$CN_DIR/default.zip" -d "$CN_DIR"
  info "正在执行客户端汉化 (node localize.js --auto-restore)..."
  (cd "$CN_DIR" && "$NODE_BIN" localize.js --auto-restore)
  ok "客户端 v$APP_VERSION 简体中文汉化完成"
fi

# 6. 安装右上角上下文仪表盘 (antigravity-context-viewer)
if [[ "$INSTALL_METER" -eq 1 ]]; then
  METER_DIR="$WORK_DIR/antigravity-context-viewer"
  if [[ -d "$METER_DIR/.git" ]]; then
    info "更新本地 antigravity-context-viewer..."
    git -C "$METER_DIR" checkout -- src/renderer/ meter-renderer.js meter-accounts.js 2>/dev/null || true
    git -C "$METER_DIR" pull --ff-only || warn "git pull 跳过，继续使用当前本地版本"
  else
    info "拉取 antigravity-context-viewer（浅克隆）..."
    git clone --depth 1 "$METER_REPO_URL" "$METER_DIR"
  fi

  TOPBAR_PATCH="$SCRIPT_DIR/patches/topbar-account-switcher.patch"
  if [[ -f "$TOPBAR_PATCH" ]]; then
    if ! grep -q 'id="badge-account"' "$METER_DIR/src/renderer/template.html" 2>/dev/null; then
      info "注入右上角一键快捷切号按钮补丁..."
      if git -C "$METER_DIR" apply --check "$TOPBAR_PATCH" 2>/dev/null; then
        git -C "$METER_DIR" apply "$TOPBAR_PATCH"
        (cd "$METER_DIR" && "$NODE_BIN" scripts/build-renderer.js)
        ok "右上角快捷切号渲染层构建完成"
      else
        warn "右上角快捷切号补丁与当前上游版本存在偏移，已跳过该补丁（仍可在仪表盘内切换账号）。"
      fi
    fi
  fi

  info "关闭看板自带旧版客户端汉化（避免与 v$APP_VERSION 汉化冲突）..."
  (cd "$METER_DIR" && "$NODE_BIN" cli.js enhance --lang en)

  info "将右上角仪表盘面板语言设为简体中文 (zh-CN)..."
  (cd "$METER_DIR" && "$NODE_BIN" -e '
    const mc = require("./meter-collector");
    mc.saveCustomPlanSettings({ panelLanguage: "zh-CN", uiPreferences: { panelLanguage: "zh-CN" } });
  ')

  info "正在将仪表盘持久化安装到 Antigravity..."
  (cd "$METER_DIR" && "$NODE_BIN" cli.js install --force-mac-asar --path "$ASAR_PATH")
  ok "右上角中文仪表盘安装完成"
fi

# 7. 可选重签
if [[ "$AUTO_RESIGN" -eq 1 ]]; then
  info "正在清理隔离属性并执行本地 ad-hoc 重签..."
  xattr -cr "$APP_BUNDLE"
  codesign --force --deep --sign - "$APP_BUNDLE"
  ok "本地重签完成"
fi

echo ""
ok "全部安装完成！现在可以直接打开 Antigravity 使用。"
if [[ "$AUTO_RESIGN" -eq 0 ]]; then
  echo "提示：如果打开时 macOS 提示「应用已损坏，无法打开」，请运行："
  echo "  xattr -cr \"$APP_BUNDLE\" && codesign --force --deep --sign - \"$APP_BUNDLE\""
fi
