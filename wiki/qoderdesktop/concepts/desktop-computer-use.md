# Computer Use Agent（桌面操作智能体）

> Beta 能力，通过 `/computer-use` 让 Agent 操作本机 GUI，跨越"只能改代码"到"能用软件"的边界；平台行为差异明显且需系统级权限。

## 概述

Computer Use Agent 把 Agent 的行动范围从文件系统与终端扩展到**桌面图形界面**：点击、输入、读屏。它适用于没有 API、只能靠 UI 操作的工作流（旧系统录入、桌面工具链、跨应用搬运）。当前处于 **Beta**，且 macOS 与 Windows 的执行体验差别很大。

## 详细内容

### 系统要求与权限

| 项目 | 要求 |
|------|------|
| 操作系统 | **macOS 14+** 或 **Windows 10+** |
| 权限（macOS） | **辅助功能** + **屏幕录制** |
| 状态 | Beta |
| 调用 | `/computer-use` |

### 平台行为差异（关键）

| 维度 | macOS | Windows |
|------|-------|---------|
| 执行方式 | **后台执行，不抢占焦点** —— 你可以继续干别的 | **前台可见**，Agent 操作会占用界面 |
| 中断方式 | 通过对话/任务控制中断 | 额外支持 **Esc 键中断** |
| 弹窗处理 | — | **自动检测弹窗并合成处理** |

**双击 Command 键 = 应用窗口快照**（macOS）：快速把当前应用窗口作为视觉上下文交给 Agent，是最省事的"让它看一眼"操作。

### 执行策略

| 策略 | 行为 |
|------|------|
| **Ask every time** | 每次 GUI 操作都请求确认（最安全） |
| **Auto-run** | 自动执行（效率最高，风险最大） |
| **Disabled** | 关闭该能力 |

### 可用性约束（易踩坑）

| 宿主 | 支持情况 |
|------|---------|
| **Editor Window** | **全模式支持** |
| **Quest Window** | **仅 Experts 模式支持** |

也就是说：在 Quest 的 Agent 模式下 `/computer-use` 不可用，需要 GUI 操作的长程任务必须在创建任务时就选 Experts 模式（模式创建后不可切换），见 [[desktop-experts]] 与 [[desktop-quest]]。

### 风险与治理建议

Computer Use 拥有**跨应用、跨账号**的操作能力，风险远高于文件编辑：

- 首次使用建议先用 **Ask every time**，确认 Agent 的操作意图稳定后再考虑 Auto-run。
- 屏幕录制权限意味着屏幕内容会进入模型上下文 —— 操作前关掉含密钥、私信、财务信息的窗口。
- 用 [[desktop-hook-system]] 在 `PreToolUse` / `PermissionRequest` 事件上做二次门禁与审计留痕；本地已存在的三重安全检测机制见 [[desktop-security-audit]]。
- 多模态是前置依赖，Lite 档模型不支持，见 [[desktop-model-system]]。

### Desktop 与其它产品的边界

Computer Use 是**桌面宿主能力**，依赖真实的本机图形会话与系统权限，CLI 无等价能力。QoderWork 侧的对应能力见 [[qw-computer-use]]；云端环境的隔离执行见 [[container-sandbox]]。需要操作网页而非桌面应用时用 [[desktop-browser-agent]]，成本与风险都更低。

## 交叉引用

- [[desktop-chat-modes]] — 专用 Agent 可用性矩阵（Quest Agent 模式不支持）
- [[desktop-experts]] — Quest 侧唯一支持 Computer Use 的模式，含 UI 操作者角色
- [[desktop-browser-agent]] — 网页任务的低风险替代方案
- [[desktop-hook-system]] — 用 `PreToolUse` / `PermissionRequest` 做操作门禁
- [[desktop-security-audit]] — 本地三重安全检测与 Hook 脚本实现
- [[desktop-model-system]] — 多模态依赖与档位限制
- [[qw-computer-use]] — QoderWork 侧的 Computer Use

## 来源

- raw/qoderdesktop/user-guide/chat/computer-use-agent.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/experts-mode.md [official-docs] 2026-08-15
