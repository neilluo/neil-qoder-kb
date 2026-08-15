# QoderWork 安装指南（macOS / Windows）

> macOS 需 **14+**，Windows 需 **10 64-bit+**，均约 500 MB；Windows 提供**系统版 / 用户版**两种安装包（后者免管理员权限）；配置目录 `~/.qoderwork` / `%USERPROFILE%\.qoderwork`。

## 概述

QoderWork 是独立的原生桌面应用——**不存在「在 Qoder 里切到 QoderWork 标签」这回事**。安装包统一从 [qoderwork.com](https://qoderwork.com/) 下载，登录后直接落在主工作界面。

它与 Qoder Desktop、Qoder CLI **共用同一套账户体系**，Credits 余额和套餐权益在所有 Qoder 产品之间通用（见 [[acct-billing-model]]）。

## 详细内容

### 系统要求对照

| 要求 | macOS | Windows |
| :--- | :--- | :--- |
| 操作系统 | **macOS 14 或更高版本** | **Windows 10 (64-bit) 或更高版本** |
| 架构 | Apple Silicon 或 Intel | x86_64 (AMD64) |
| 存储空间 | 应用约 500 MB，**另需预留任务产物空间** | 500 MB 可用空间 |
| 网络 | 稳定连接（登录、调用模型、下载技能） | 稳定连接 |

**低于 macOS 14 无法启动**——先在「系统设置 → 通用 → 软件更新」升级。macOS 侧对存储的措辞更保守（要另算产物空间），因为产物直接落在你的工作文件夹里（见 [[qw-file-management]]）。

### 安装包选择

| 平台 | 包类型 | 差异 |
| :--- | :--- | :--- |
| macOS | **ARM64（Apple Silicon）** | M 系列芯片的 Mac |
| macOS | **X64（Intel）** | Intel 芯片的 Mac |
| Windows | **X64 (System) 系统版** | 装到 `Program Files`，**所有 Windows 账户可用**，安装需**管理员权限** |
| Windows | **X64 (User) 用户版** | 装到 `%LOCALAPPDATA%`，**仅当前账户可用**，**免管理员权限** |

两侧的包功能完全一致。选择建议：

- macOS——下载页会自动标出与你当前 Mac 匹配的版本（标记「Your Mac」）。不确定芯片型号时点  →「关于本机」。
- Windows——**拿不准就选用户版**：不需要管理员权限，最省事。公司统一管控的电脑尤其如此。

### 安装步骤差异

| 步骤 | macOS | Windows |
| :--- | :--- | :--- |
| 安装介质 | `.dmg`，把 QoderWork 图标拖到 **Applications** | `.exe` 安装向导，选路径 → 安装 |
| 安装后位置 | `/Applications/QoderWork.app` | `Program Files`（系统版）或 `%LOCALAPPDATA%`（用户版） |
| 启动方式 | 启动台 / Spotlight（`⌘ + 空格`）/ 应用程序文件夹 | 开始菜单搜索「Qoder」/ 桌面快捷方式 |
| 首次启动拦截 | **Gatekeeper**：提示「Apple 无法检查其是否包含恶意软件」→ 系统设置 → 隐私与安全性 → 下拉到底 → **仍然打开**（仅一次） | **Defender SmartScreen**：「Windows 已保护你的电脑」→ **更多信息 → 仍要运行** |
| 装完清理 | 在 Finder 边栏**弹出 `.dmg` 磁盘映像**，避免每次开机自动挂载 | — |

macOS 建议把应用**固定到 Dock**。

### 登录与首次进入

全新安装后会引导登录：可用已有 Qoder 账号，或注册新账号（支持邮箱注册与第三方登录）。已登录用户不会看到登录页——QoderWork 保留登录态、恢复之前的任务、直接进主界面。

账户区域**始终在窗口左下角**，点头像展开菜单（套餐到期 / 设置 / 偏好设置 / 帮助文档 / 更新日志 / 关于我们 / 退出登录）。

登录后落在主工作界面，左侧侧边栏提供：**新任务**、**专家套件 / 技能 / 连接器**、**定时任务**、**IM 频道**、**任务 / 频道**（历史）。完整界面地图见 [[qw-ui]]。

### 更新

两平台机制相同：默认后台检查新版本，有新版时在右下角或菜单栏弹提示——**你点击确认后才会下载并重启更新，不会未经确认替换当前版本**。

手动检查入口不同：

| 平台 | 入口 |
| :--- | :--- |
| macOS | 顶部菜单栏 **QoderWork → 检查更新** |
| Windows | 菜单栏 **帮助 → 检查更新** |

设置面板的「**更新应用**」分组与上述入口等效；已是最新版会显示「当前已是最新版」（见 [[qw-settings]]）。

### 卸载与彻底清理

| 平台 | 卸载应用 | 清理配置数据 |
| :--- | :--- | :--- |
| macOS | Dock 右键 → 退出 → 访达 → 应用程序 → 拖入废纸篓 → 清空 | `rm -rf ~/.qoderwork` |
| Windows | 设置 → 应用 → 已安装的应用 → 搜「Qoder」→ ⋯ → **卸载** | 删除 `%USERPROFILE%\.qoderwork` |

**删除配置目录会清除尚未同步到云端的本地任务历史**。官方建议：担心残留信息时，先在账户菜单执行一次「退出登录」。

三个容易踩的关联点：

1. `~/.qoderwork/settings.json` 就是 [[qw-hooks]] 的**唯一**配置文件，卸载清理会一并删掉。
2. **意识目录不在这里**——它在 `~/qoderwork/awareness/main`（注意没有前导点），删 `~/.qoderwork` 不会删记忆文件。想彻底清理需另行处理，想保留记忆则应先用 [[qw-memory]] 的「备份与恢复」导出。
3. Windows 卸载时搜索关键词是「**Qoder**」而非「QoderWork」，开始菜单里也是搜「Qoder」——与 Qoder Desktop 并存时注意别卸错。

### 待澄清

- 官方未提供 Linux 版本的任何说明。
- Windows 侧未提及 Computer Use / 应用快照 / 语音输入所需的权限模型（macOS 文档才有系统权限清单），跨平台能力差异待验证 `[inferred]`。

## 交叉引用

- [[qw-quickstart]] — 装完后 5 分钟跑通第一个任务
- [[qw-ui]] — 登录后落地的主界面结构
- [[qw-settings]] — 「更新应用」分组、系统权限、开机自启动
- [[qw-hooks]] — 配置文件 `~/.qoderwork/settings.json` 与卸载清理的关系
- [[qw-memory]] — 意识目录 `~/qoderwork/awareness/main` 独立于配置目录
- [[acct-billing-model]] — 与 Desktop / CLI 共享账号与 Credits
- [[ps-what-is-qoder]] — Qoder 产品家族定位，理解 QoderWork 为何是独立应用
- [[desktop-quickstart]] — Qoder Desktop 的安装与起步（另一个产品，独立安装）
- [[rn-qoderwork]] — 版本历史与更新日志

## 来源

- raw/qoderwork/install-macos.md [official-docs] 2026-08-15
- raw/qoderwork/install-windows.md [official-docs] 2026-08-15
- raw/qoderwork/settings.md [official-docs] 2026-08-15 — 更新应用、开机自启动、系统权限
- raw/qoderwork/hooks.md [official-docs] 2026-08-15 — `~/.qoderwork/settings.json`
- raw/qoderwork/memory.md [official-docs] 2026-08-15 — `~/qoderwork/awareness/main`
