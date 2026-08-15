# 执行环境与终端沙箱

> Desktop 的执行安全是分层的：Agent 模式对风险命令要确认、Experts 模式把危险命令自动丢进沙箱；代码改动可隔离到 Git 工作树（默认最多保留 15 个），任务还可起在 SSH / WSL / Dev Container 中。

## 概述

"让 Agent 自己跑命令"的风险来自两处：命令本身可能有破坏性，改动可能污染你正在用的工作区。Desktop 分别用**终端沙箱**（约束命令能碰到什么）和**执行环境/工作树**（约束改动落在哪里）来处理。两者正交，可以叠加。

## 详细内容

### 分层安全模型：两种模式的命令执行策略

| | Agent 模式 | Experts 模式 |
|---|---|---|
| 常规命令 | **直接执行** | **直接执行**，且**不查用户黑名单** |
| 风险类别命令 / 命中用户黑名单 | **弹确认** | — |
| 危险命令 | 需确认 | **自动放进沙箱执行**（不打断你） |
| 权限升级 | — | 沙箱内失败时走**权限升级流程**（5 步）请求放行 |

关键差异：Experts 模式为了无人值守的连续性，**不检查用户黑名单**，改为用沙箱兜底。也就是说黑名单在 Experts 模式下不是你的安全网 —— 想要确定性拦截必须用 Hooks 的 `PreToolUse` / `PermissionRequest`（见 [[desktop-hook-system]]），本地已有的三重检测实现见 [[desktop-security-audit]]。

### 沙箱的平台要求

| 平台 | 实现 | 前置条件 |
|------|------|---------|
| **macOS** | Seatbelt | **开箱即用**，无需安装 |
| **Windows** | Qoder 自研沙箱引擎 | 支持 **Win7+**，**不需要 WSL** |
| **Linux** | bubblewrap（`bwrap`） | **需自行安装**；Qoder 会自动识别 `apt` / `dnf` / `yum` / `pacman` / `zypper` 并提示安装；未安装则**降级为无沙箱执行** |

Linux 上"以为有沙箱其实没有"是最危险的静默失败点 —— 部署前确认 `bwrap` 存在。

### 沙箱内的文件系统视图

- **工作区可写**；
- **其余路径只读**；
- **`~/.ssh` 不可见**（凭据隔离）。

### 沙箱的四条限制（官方明示）

1. **域名级网络过滤仍在规划中** —— 当前不要指望沙箱能按域名精细放行/拦截。
2. **Docker 容器内运行时隔离能力受限**。
3. Windows 使用**用户态机制**实现（与 macOS 内核级 Seatbelt 的强度不同）。
4. **Powerlevel9k / 10k 等重型 shell 主题会干扰命令输出解析** —— Agent 读不到干净结果时先怀疑提示符。

### 执行环境：Local vs Worktree

| 维度 | Local（本地工作区） | Worktree（Git 工作树） |
|------|-------------------|----------------------|
| 改动落点 | 直接改你当前工作区 | 独立目录，互不干扰 |
| 并行任务 | 会互相踩 | **可并行多个任务** |
| 前置条件 | 无 | **必须是 Git 仓库** |
| 适合 | 小改动、需要即时看到效果 | 长程任务、多任务并行、实验性改动 |

**创建工作树（4 步）** 时有一个 **「包含未提交变更」** 开关：打开则把当前未提交的改动一起带进新工作树。

**移交回本地**：要求**本地工作区干净**，否则无法移交 —— 先提交或 stash。

**初始化脚本**：工作树可配置创建后自动执行的初始化脚本（装依赖、生成配置等），避免每个新工作树都要手动 bootstrap。

**最大保留数**：默认**最多保留 15 个工作树**，超出后需清理。批量跑定时任务时容易撞上限，见 [[desktop-scheduled-tasks]]。

### Start in：任务的起始运行位置

创建任务时的 **Start in** 可选：

- **本地**
- **SSH**（远程主机）
- **WSL**（Windows 子系统）
- **Dev Container**

这决定了命令实际在哪台机器/哪个容器里执行，与"改动落在 Local 还是 Worktree"是两个独立维度。

### Desktop 与 CLI 的差异边界

| 维度 | Desktop | CLI |
|------|---------|-----|
| 沙箱 | 三平台实现（Seatbelt / 自研 / bwrap），Experts 模式自动兜底 | 权限模型见 [[cli-permission-model]] |
| 工作树 | GUI 创建、初始化脚本、上限 15、可移交 | 需手动 `git worktree` 管理 |
| 远程执行 | Start in 下拉选 SSH / WSL / Dev Container | 见 [[cli-cloud-remote]] |
| 云端隔离 | 不适用 | 容器沙箱见 [[container-sandbox]] |

## 交叉引用

- [[desktop-experts]] — Experts 模式的不查黑名单 + 自动沙箱策略来源
- [[desktop-hook-system]] — 用 `PreToolUse` 做确定性命令拦截
- [[desktop-security-audit]] — 本地 Hook 脚本实现的三重安全检测
- [[desktop-scheduled-tasks]] — 定时任务与工作树上限的相互影响
- [[desktop-spec-driven]] — 长程任务为何优先选 Worktree
- [[desktop-troubleshooting]] — 终端执行异常、shell integration、`bwrap` 缺失
- [[cli-permission-model]] — CLI 侧命令授权模型
- [[container-sandbox]] — 云端容器沙箱对照

## 来源

- raw/qoderdesktop/user-guide/quest/terminal-and-sandbox.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/execution-environments.md [official-docs] 2026-08-15
- raw/qoderdesktop/troubleshooting/terminal-execution-exceptions.md [official-docs] 2026-08-15
