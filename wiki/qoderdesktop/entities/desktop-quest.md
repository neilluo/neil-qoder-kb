# Quest（自主委派工作台）

> Agent-first 的独立视窗：多任务并行调度 + 多专家协同，三栏布局提供任务看板、进度追踪与产物审查，实现"定义目标，审查结果"的工作范式。

## 概述

Quest 是 Desktop 的第二主视图，专为把长程多步任务交给 Agent 持续执行而设计。与 Editor 的根本区别不是界面，而是**你的角色**：Editor 里你是执行者，Quest 里你是委派者与审查者。Quest 也是 Spec 驱动、Experts 模式、实时语音、定时任务这些能力的唯一宿主。

## 详细内容

### 两种子模式（创建后不可切换）

| 模式 | 定位 | 适用场景 |
|------|------|----------|
| **Agent 模式** | 单智能体自主执行 | 端到端交付单一任务 |
| **Experts 模式** | 多智能体协同并行 | 全栈开发、技术调研、疑难修复；见 [[desktop-experts]] |

⚠️ **模式在任务创建时确定，后续不可切换**。这条约束有连带影响：`/computer-use` 仅 Experts 模式可用、`/ultra-review` 在 Agent 模式不可用 —— 创建前就得想清楚，完整可用性矩阵见 [[desktop-chat-modes]]。

### 四项核心能力

- **多任务并行调度**：多项目、多任务统一界面统筹（配合工作树隔离，见 [[desktop-execution-env]]）
- **多智能体专家协同**：从 Coding 到交付端到端执行
- **知识与记忆沉淀**：持续沉淀项目知识与任务经验，见 [[desktop-knowledge-engine]]
- **自定义专家团队**：定义角色、流程与能力边界

### 三栏布局

| 区域 | 内容 |
|------|------|
| **左：任务管理** | 工作区组织、任务状态（Running / Action Required / Ready / Error）、My Quests 看板 |
| **中：会话区** | 对话记录、执行步骤、输入框（`@` 引用 / 模型选择 / 语音）、变更概览 |
| **右：功能区** | 概要（Progress / 引用）、审查与提交（Diff / Git）、终端 / 浏览器 / Spec / Supabase |

各面板的深入说明：审查与提交见 [[desktop-scheduled-tasks]]，终端与沙箱见 [[desktop-execution-env]]，浏览器见 [[desktop-browser-agent]]，Spec 见 [[desktop-spec-driven]]，Supabase 见 [[desktop-supabase]]。

### 任务生命周期与介入手段

| 手段 | 作用 |
|------|------|
| Pause / Resume | 暂停与恢复；暂停中改目标**立即生效** |
| Steer | 中途接管、批量给指令 |
| Fork | 从某个节点分叉出新任务（**从语音任务 Fork 出的是普通 Agent Quest，不继承语音能力**） |
| 定时 | 把任务设为周期执行，见 [[desktop-scheduled-tasks]] |

### 拓展功能入口

- **知识中心**：Repo Wiki + 知识卡片 + Memory，见 [[desktop-memory]]
- **插件市场**：官方插件扩展能力，见 [[desktop-extensions-guide]]
- **设置**：系统与偏好配置（含目标驱动回合上限、工作树上限、语音设置等）

### 平铺布局

支持拖拽拆分多窗格并行比对多任务输出，**布局跨会话保留**。

### 注意事项

- **任务开始后不能切换模式**；
- **编辑消息会触发工作区文件回滚** —— 想改措辞时先确认没有想保留的中间产物；
- 定时任务要求 **IDE 常驻**（关掉 IDE 不会触发），见 [[desktop-scheduled-tasks]]；
- 工作树**默认最多保留 15 个**，见 [[desktop-execution-env]]。

### Desktop 与 CLI 的差异边界

Quest 的价值主要在编排与可视化（看板、三栏、平铺、Diff 审查），CLI 侧对应的是会话与任务追踪机制（见 [[cli-session]]、[[cli-task-tracker]]、[[cli-workflow-engine]]），没有图形工作台。移动端可远程查看与驱动 Quest，见 [[desktop-remote-deeplink]] 与 [[mob-cloud-tasks]]。

## 交叉引用

- [[desktop-editor]] — 主编码视图，与 Quest 的场景分界
- [[desktop-experts]] — Experts 模式的角色与执行策略
- [[desktop-spec-driven]] — Spec 与目标驱动的任务组织范式
- [[desktop-scheduled-tasks]] — 定时任务、任务管理与审查提交
- [[desktop-execution-env]] — 工作树、沙箱与 Start in 选项
- [[desktop-voice]] — 实时语音仅在 Quest 可用
- [[desktop-chat-modes]] — 两种模式下各能力的可用性矩阵
- [[cli-workflow-engine]] — CLI 侧任务编排对照

## 来源

- raw/qoderdesktop/user-guide/quest/overview.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/agent-mode.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/task-management.md [official-docs] 2026-08-15
- raw/qoderdesktop/overview.md [official-docs] 2026-08-15
