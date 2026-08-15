# Editor（编辑器）

> Desktop 的主编码视图：NEXT 行间建议预测、行间会话、智能会话面板（Ask / Agent）三个入口，加上 `/` 自定义指令与行为推荐卡片，把 AI 嵌进编码现场而不打断手感。

## 概述

Editor 面向**在写代码的人**：你在光标处、在这几行、在这个文件里需要帮助。它与 Quest 的分工是"改动小而密 vs 任务长而自主"（见 [[desktop-quest]]）。Editor 的 Chat 面板支持 Ask / Agent 与各专用 Agent，但**没有实时语音**（见 [[desktop-voice]]）。

## 详细内容

### 三大交互入口

| 入口 | 快捷键 | 作用 |
|------|--------|------|
| **NEXT 代码建议** | `⌥P` / `Alt+P` 唤出，`Tab` 接受，`Esc` 拒绝 | 基于完整代码上下文 + 最近修改 + 光标位置动态预测变更 |
| **行间会话** | `⌘I` / `Ctrl+I`，`⌘⏎` / `Ctrl+Enter` 应用 | 在代码上下文中直接对话生成代码 |
| **智能会话面板（Chat）** | `⌘L` / `Ctrl+L` | 右侧面板，选 Ask / Agent 或专用 Agent 处理复杂任务 |

### NEXT 的五项能力与交互细节

能力：光标附近**一次性多行编辑**、基于最近更改与此前接受的编辑给建议、**文件内跳转到下一个建议**、**自动导入依赖**、**跨文件修改建议**（不必手工找相关改动）。

| 交互 | 行为 |
|------|------|
| 展示形式 | **自动选择**：改动 + 提示合计宽度**超过编辑器宽度**则 **Inline**，否则 **Side by Side** 便于对比 |
| 接受 / 拒绝 | 悬停点 **接受/拒绝**，或 `Tab` 接受、`Esc` 拒绝 |
| 下一处不在视野内 | 点 **Tab to Jump** 或按 `Tab` 跳转；**跨文件**同样用 Tab to Jump 直接跳到目标文件 |
| 预览改动 | 按住 `⌥`（macOS）/ `Alt`（Windows）预览，松开恢复原始代码 |

JetBrains 侧的对应能力见 [[jb-next]]，产品形态差异见 [[jb-vs-desktop]]。

### Ask vs Agent

| 维度 | Ask（智能问答） | Agent（智能体） |
|------|----------------|-----------------|
| 定位 | 问答，不修改代码 | 自主编码，端到端完成任务 |
| 能力 | 基于上下文回答、给建议 | 文件编辑、终端命令、项目搜索、MCP 工具 |
| 适用 | 快速问答、解释代码 | 多文件修改、实现功能、调试修复 |

完整模式矩阵（含 Plan Agent 与 Browser / Computer Use / Ultra Review 的可用性）见 [[desktop-chat-modes]]，Agent 的内部机制见 [[desktop-agent-mode]]。

### 自定义指令（`/` Commands）

把常用提示词、固定流程与项目约定封装成可复用命令；在对话框输入 `/` 浏览、筛选、调用。

| 特性 | 用户级指令 | 项目级指令 |
|------|-----------|-----------|
| 作用范围 | 当前用户的**所有项目** | **仅当前项目**根目录及子目录 |
| 存储路径 | macOS/Linux `~/.qoder/commands/`；Windows `C:\Users\<username>\.qoder\commands\` | `<项目根>/.qoder/commands/` |
| 目录组织 | 支持在 `commands` 下按文件夹分类 | 同 |
| 共享 | 仅本人，**不支持跨设备同步**（需手动迁移文件） | **可随 Git 与团队共享** |

**命名规则**：仅小写字母、数字、连字符 `-`、下划线 `_`；不能为空；建议 ≤100 字符；**同一作用范围内不得重名**。同名的用户级与项目级指令并存时，列表会附作用范围标识。

**创建**：Qoder IDE 设置 → 指令页 → **添加**；或在对话框输入 `/` 点 **添加指令**。创建项目级指令前必须**先打开目标项目**。

也可以通过 DeepLink `/command`（参数 `name` / `text` / `description` / `scope`）一键分发，见 [[desktop-remote-deeplink]]。CLI 侧对照见 [[cli-command-system]]。

### 会话独立窗口

进行中的对话可拆分到单独窗口运行，适用于多任务并行监控与分屏对照。

### 行为推荐卡片

Agent 完成任务后自动推荐下一步：

| 卡片 | 触发与作用 |
|------|-----------|
| **Review Code Changes** | 审查本轮代码变更；更深的多视角审查走 [[desktop-ultra-review]] |
| **Run Feature Test** | 检测到**前端文件变更**时触发浏览器验证，底层是 [[desktop-browser-agent]] |
| **AI Suggestion** | 根据上下文自主生成的后续建议 |

### 与 Quest 的分界

| 场景 | 用 Editor | 用 Quest |
|------|----------|---------|
| 改几行 / 补个函数 | ✅ NEXT、行间会话 | 过重 |
| 一个功能，需要盯着 | ✅ Chat + Agent | 也可 |
| 长程多步、想撒手 | 不合适 | ✅ 见 [[desktop-quest]] |
| 多任务并行 / 多专家协同 | 不支持 | ✅ 见 [[desktop-experts]] |
| 实时语音对话 | **不支持** | ✅ 见 [[desktop-voice]] |

### Desktop 与 CLI 的差异边界

NEXT、行间会话、行为推荐卡片都是**编辑器内联 UI**，CLI 无对应形态。真正共享的是 `/` 指令体系（`.qoder/commands/`，见 [[cli-command-system]]）与 Rules、Hooks 等配置资产。

## 交叉引用

- [[desktop-quest]] — 独立视窗，面向长程自主委派
- [[desktop-chat-modes]] — Chat 面板的模式全貌与可用性矩阵
- [[desktop-agent-mode]] — Agent 模式的工具调度与变更审阅机制
- [[desktop-knowledge-engine]] — Agent 的项目认知来源
- [[desktop-rules]] — 规则系统引导输出
- [[desktop-context-engineering]] — `@` 引用、附件与索引
- [[cli-command-system]] — CLI 侧 `/` 指令体系
- [[jb-next]] — JetBrains 插件侧的 NEXT

## 来源

- raw/qoderdesktop/user-guide/chat/overview.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/next-edit-suggestion.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/inline-chat.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/commands.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/keyboard-shortcuts.md [official-docs] 2026-08-15
- raw/qoderdesktop/overview.md [official-docs] 2026-08-15
