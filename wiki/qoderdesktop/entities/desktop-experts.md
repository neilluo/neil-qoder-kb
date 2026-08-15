# Experts（多专家智能体模式）

> Quest 的多智能体协同模式，由 Lead Agent 统筹 6 类专业角色并行推进，官方内部测试显示交付质量提升约 67%。

## 概述

Experts 是 Quest 两种执行模式之一（另一种是单智能体的 Agent 模式），面向"一个人干不完、需要分工"的复合任务。Lead Agent 负责拆解与调度，调研、开发、测试、审查、UI 操作、故障诊断各由专门角色承担，彼此并行且上下文相对独立。模式在任务创建时确定，**后续不可切换**。

## 详细内容

### 七个角色

| 角色 | 职责 |
|------|------|
| **Lead Agent** | 理解需求、拆解任务、调度其余专家、汇总结论；**不支持自定义** |
| **调研员** | 检索代码库与外部资料，产出事实依据 |
| **全栈工程师** | 实际编码实现（前后端） |
| **QA** | 设计与执行验证、跑测试 |
| **代码审查员** | 审查改动的正确性与影响面 |
| **UI 操作者** | 驱动界面完成操作类任务（依赖 Computer Use，见 [[desktop-computer-use]]） |
| **故障诊断工程师** | 定位缺陷根因 |

### 适用场景

三类任务最能吃到并行收益：

- **全栈开发** —— 前后端 + 测试 + 审查可同时推进。
- **技术调研** —— 多个调研方向并行取证后合并结论。
- **疑难修复** —— 诊断、复现、修复、验证形成流水线。

### 自定义专家团

除 Lead Agent 外，每个专家可单独配置：

| 可配置项 | 约束 |
|---------|------|
| 模型选择 | 仅 **Auto（~1.0×）** 与 **Ultimate（~1.6×）** 两档可选，见 [[desktop-model-system]] |
| 追加提示词 | **≤ 10,000 字符** |
| Skills | 指定该专家可用的技能，见 [[desktop-extensions-guide]] |
| MCP | 指定该专家可用的 MCP 服务，见 [[desktop-mcp]] |

**Expert Team Canvas（专家团全景图）** 提供整个专家团的结构与协作关系视图，便于确认角色边界与流程是否符合预期。

### 执行与介入策略

Experts 模式的自治程度明显高于 Agent 模式：

- **终端命令自动运行**，非风险命令直接执行，且**不查用户黑名单**；危险命令**自动进沙箱**执行而非停下来问你。详见 [[desktop-execution-env]]。
- **仅三种情形需要你介入**：
  1. 命中黑名单 / 高风险命令；
  2. 工具调用次数达到上限；
  3. 任务确实需要人工强干预。
- **消息队列与引导（Steer）**：Agent / Ask 模式下你的新消息会排队等本轮结束；Experts 模式下 Lead Agent 会**主动批量接管**排队消息并重新分配。

### 与其它能力的关系

- **Computer Use**：`Editor Window` 全模式支持，`Quest Window` **仅 Experts 模式支持** —— 需要 Agent 操作 GUI 时必须选 Experts。
- **Ultra Review**：在 **Quest 视窗的 Agent 模式下不可用**；Experts 模式内置代码审查员角色，承担同类职责。
- **Goal / Spec 驱动**：Experts 可与目标驱动执行叠加，把多角色协同放进多回合自治循环，见 [[desktop-spec-driven]]。

### Desktop 与 CLI 的差异边界

Experts 是 **Quest 视窗特有的图形化多智能体编排**（角色面板、Expert Team Canvas、专家级模型与 Skill 绑定）。CLI 侧的多智能体协作走 [[cli-subagent]] 的 subagent 调度模型：由主 Agent 按 `description` 选择子代理，没有预置的固定角色班底，也没有 Lead Agent 的批量接管与全景图。[inferred]

## 交叉引用

- [[desktop-quest]] — Experts 所在的 Quest 视窗与两种子模式对比
- [[desktop-chat-modes]] — Ask / Agent / Plan Agent 与 Experts 的整体模式版图
- [[desktop-execution-env]] — Experts 模式下终端命令与沙箱的差异化策略
- [[desktop-computer-use]] — Quest 侧仅 Experts 支持 GUI 操作
- [[desktop-ultra-review]] — Quest Agent 模式不可用，Experts 由审查员角色替代
- [[desktop-model-system]] — Experts 的两档模型限制与成本倍率
- [[desktop-extensions-guide]] — 为专家挂载 Skills / MCP 的配置方式
- [[cli-subagent]] — CLI 侧多智能体协作的实现路径

## 来源

- raw/qoderdesktop/user-guide/quest/experts-mode.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/overview.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/chat/tools.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/terminal-and-sandbox.md [official-docs] 2026-08-15
