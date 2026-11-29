# antigravity-chinese-v1

macOS 下 **Antigravity 客户端深度简体中文 + 右上角中文上下文/Token 仪表盘** 一键复用安装套件。

整合了两个社区开源项目，自动处理版本匹配与防冲突配置：
- **客户端界面汉化**：自动匹配本机 Antigravity 版本，拉取并校验 [Antigravity-Chinese-Localization](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization) 对应版本的预制汉化包；
- **右上角上下文与额度仪表盘**：拉取 [antigravity-context-viewer](https://github.com/elviscjn-cjn/antigravity-context-viewer)，自动关闭其自带的旧版客户端汉化模块（避免两套汉化冲突），并将仪表盘自身面板语言永久设为 **简体中文 (`zh-CN`)**；
- **右上角一键快捷切号**：通过内置补丁（`patches/topbar-account-switcher.patch`）直接在顶栏右侧新增 **`⇄ 切号`** 按钮与下拉菜单，支持查看各账号剩余额度、**自动高亮推荐额度最高/最新可用的备用 AI 账号（`★ 推荐`）**、**一键启用预设自动切号规则（剩余 `<10%` 且生成空闲时自动切往最高额度账号）**、导入当前账号、添加备用账号与一键切号（自动同步 macOS Keychain / `state.vscdb` / CLI 凭据并保留本地全部会话）。

安装完成后**无需后台守护进程、无需额外启动器**，以后每次直接打开原版 Antigravity 就是完整的简体中文 + 右上角中文仪表盘。

---

## 前置条件（macOS）

1. 已安装 **Node.js ≥ 22.4** 与 **Git**。
2. 在 macOS 开启「终端」的 **App 管理** 权限（否则修改 `/Applications/Antigravity.app` 会报 `EPERM: operation not permitted`）：
   - 打开 **系统设置 → 隐私与安全性 → App 管理**
   - 开启 **终端（Terminal）** 开关后重启终端。
3. 执行前按 **`Cmd + Q`** 完全退出 Antigravity。

---

## 快速使用

```bash
git clone git@github.com:ButchCating/antigravity-chinese-v1.git
cd antigravity-chinese-v1
chmod +x install.sh restore.sh status.sh

# 一键安装（客户端汉化 + 右上角中文仪表盘）
./install.sh
```

### 常用参数

```bash
# 安装完成后自动执行去隔离与本地重签
./install.sh --resign

# 仅安装客户端汉化（不装右上角仪表盘）
./install.sh --chinese-only

# 仅安装右上角中文仪表盘（不改动客户端汉化）
./install.sh --meter-only

# 查看当前安装状态
./status.sh

# 仅卸载仪表盘（保留客户端汉化）
./restore.sh --meter-only

# 还原为官方原版 app.asar
./restore.sh
```

---

## 客户端更新后如何重新应用

当 Antigravity 官方推送新版本后，等上游发布对应版本汉化包，只需退出 Antigravity 并再次运行：

```bash
./install.sh
```

脚本会自动读取当前已安装的 Antigravity 新版本号并匹配对应的汉化包。

---

## 常见问题（macOS）

- **提示 `EPERM: operation not permitted`**：请检查「系统设置 → 隐私与安全性 → App 管理」是否已允许「终端」，授权后重启终端重试。
- **打开提示“应用已损坏，无法打开”**：运行：
  ```bash
  xattr -cr "/Applications/Antigravity.app" && codesign --force --deep --sign - "/Applications/Antigravity.app"
  ```
- **想彻底恢复官方原版签名**：重新下载官方 Antigravity 安装包覆盖安装即可。

---

## 致谢与许可

本仓库仅包含一键编排脚本，核心汉化与仪表盘功能分别来自以下开源项目：

- [antigravity-cn-community/Antigravity-Chinese-Localization](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization)（MIT License）
- [elviscjn-cjn/antigravity-context-viewer](https://github.com/elviscjn-cjn/antigravity-context-viewer)

本仓库脚本以 [MIT License](LICENSE) 发布。
