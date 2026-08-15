# Qoder Desktop 会话模式全景

> Ask / Agent / Plan Agent 三种通用会话模式 + Browser / Computer Use / Ultra Review 三类专用 Agent 的选型与能力矩阵，是 Desktop 一切对话能力的路由入口。

## 概述

Desktop 的"模式"分两层：**通用模式**（Ask、Agent，Plan Agent 内置于 Agent）决定 Agent 有没有改动权和自治度；**专用 Agent**（Browser、Computer Use、Ultra Review）通过斜杠命令按需调用，负责浏览器、GUI、代码审查这三类超出常规编码工具集的任务。选错模式是最常见的"能力看起来缺失"的原因 —— 例如未打开项目目录时默认落到 Ask，而 Ask 不支持 MCP 工具。

## 详细内容

### 通用模式对比

| 维度 | Ask（智能问答） | Agent（智能体） | Plan Agent |
|------|----------------|-----------------|------------|
| 定位 | 问答，不修改代码 | 自主编码，端到端交付 | 先出方案再动手 |
| 改文件 | 否 | 是 | **生成阶段不改文件、不执行命令** |
| 工具集 | 上下文检索、问答 | 文件编辑、终端命令、项目搜索、MCP 工具 | 只读分析 + 产出计划 |
| MCP 工具 | **不支持** | 支持 | 支持（只读） |
| 调用方式 | 面板切换 | 面板切换 | `/plan`，或 Agent 自动触发 |
| 适用 | 解释代码、快速问答 | 多文件修改、实现功能、调试修复 | 需求含糊、影响面大、需要先对齐方案 |

**Plan Agent 的 6 步流程**：内置于 Agent 模式，可由模型自动判断触发，也可用 `/plan` 显式调用；核心价值是把"理解需求 → 勘察代码 → 产出分步计划"与"执行"解耦，计划生成阶段绝不写文件、不跑命令，你确认后才进入执行。

> ⚠️ 未打开任何项目目录时 Qoder IDE **默认进入 Ask 模式**，此时模型无法调用 MCP 工具 —— 排障见 [[desktop-troubleshooting]]。

### Quest 侧的两种执行模式

Quest 视窗把模式收敛为 **Agent 模式**（单智能体）与 **Experts 模式**（多智能体协同），在任务创建时确定且**不可切换**。详见 [[desktop-quest]] 与 [[desktop-experts]]。

### 专用 Agent

| 专用 Agent | 命令 | 一句话能力 | 关键可用性约束 |
|-----------|------|-----------|---------------|
| **Browser Agent** | `/browser` | 导航、提取、交互、截图感知网页 | 可选内置浏览器或本地 Chrome，见 [[desktop-browser-agent]] |
| **Computer Use Agent** | `/computer-use` | 操作本机 GUI（Beta） | macOS 14+ / Windows 10+；**Quest 视窗仅 Experts 模式支持**，见 [[desktop-computer-use]] |
| **Ultra Review** | `/ultra-review` | 三视角并行代码审查 | **Quest 视窗的 Agent 模式下不可用**，见 [[desktop-ultra-review]] |

### 可用性矩阵

| 能力 | Editor Window | Quest / Agent 模式 | Quest / Experts 模式 |
|------|---------------|-------------------|---------------------|
| Ask / Agent 切换 | ✅ | 模式创建时固定 | 模式创建时固定 |
| Plan Agent (`/plan`) | ✅ | ✅ | ✅ |
| Browser Agent | ✅ | ✅ | ✅ |
| Computer Use | ✅（全模式） | ❌ | ✅ |
| Ultra Review | ✅ | ❌ | 由代码审查员角色承担 |
| 实时语音（Qoder Voice） | ❌ | ✅ | ✅ |

（语音能力边界见 [[desktop-voice]]。）

### 交互层通用机制

- **消息队列与引导（Steer）**：Ask / Agent 模式下新消息排队等本轮结束；Experts 模式下 Lead Agent 主动批量接管排队消息。
- **审查模式**：产出可按变更级 / 文件级 / 多文件三种粒度审查，配合 Diff 视图。
- **`/gen-image`**：对话内文生图。
- **工具集**：搜索（6 种范围）、编辑、执行命令、查找问题、更新记忆等，配合 [[desktop-memory]] 的记忆写入。

### 选型决策树

1. 只想问、不想改 → **Ask**。
2. 想直接改、需求清晰 → **Agent**。
3. 想改但需求含糊 / 影响面大 → **Agent + `/plan`**。
4. 需要跨角色分工、长程自治 → **Quest / Experts**。
5. 任务在浏览器里 → `/browser`；任务在桌面应用里 → `/computer-use`。
6. 提交前想要一次深度体检 → `/ultra-review`。

### Desktop 与 CLI 的差异边界

CLI 没有 Editor / Quest 的双视窗概念，也没有 Ask/Agent 的面板切换 —— 其行为边界由权限模型决定（见 [[cli-permission-model]]），计划能力对应 [[cli-workflow-engine]] 与 [[cli-goal-system]]。Desktop 特有的是**模式的图形化可见性**（面板切换、模式徽标）与**专用 Agent 对 IDE 宿主环境的依赖**（本地 Chrome、系统辅助功能权限、IDE 诊断信息）。[inferred]

## 交叉引用

- [[desktop-editor]] — Ask / Agent 面板与三大交互入口
- [[desktop-quest]] — Quest 侧的模式约束与三栏布局
- [[desktop-agent-mode]] — Agent 模式的工具与多文件编辑机制
- [[desktop-experts]] — 多智能体协同模式
- [[desktop-browser-agent]] — 浏览器专用 Agent
- [[desktop-computer-use]] — GUI 操作专用 Agent
- [[desktop-ultra-review]] — 代码审查专用 Agent
- [[desktop-context-engineering]] — 各模式共用的上下文引用与窗口管理
- [[cli-permission-model]] — CLI 侧以权限而非模式界定 Agent 边界

## 来源

- raw/qoderdesktop/user-guide/chat/overview.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/chat/ask.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/chat/agent.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/chat/plan-agent.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/chat/tools.md [official-docs] 2026-08-15
- raw/qoderdesktop/troubleshooting/mcp-common-issue.md [official-docs] 2026-08-15
