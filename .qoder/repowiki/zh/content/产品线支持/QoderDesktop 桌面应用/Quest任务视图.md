# Quest任务视图

<cite>
**本文引用的文件**
- [quest.md](file://raw/qoderdesktop/quest.md)
- [desktop-quest.md](file://wiki/qoderdesktop/entities/desktop-quest.md)
- [desktop-agent-mode.md](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md)
- [overview.md](file://raw/qoderdesktop/overview.md)
- [desktop-quickstart.md](file://wiki/qoderdesktop/guides/desktop-quickstart.md)
- [managed-agents-threading.md](file://wiki/cloud-agents/concepts/managed-agents-threading.md)
- [outcomes.md](file://raw/cloud-agents/outcomes.md)
- [outcome-rubric.md](file://wiki/cloud-agents/concepts/outcome-rubric.md)
- [desktop-rules.md](file://wiki/qoderdesktop/entities/desktop-rules.md)
- [desktop-knowledge-engine.md](file://wiki/qoderdesktop/entities/desktop-knowledge-engine.md)
- [qw-computer-use.md](file://wiki/qoderwork/concepts/qw-computer-use.md)
- [task-types.md](file://wiki/qoderwake/concepts/task-types.md)
</cite>

## 目录
1. [简介](#简介)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖分析](#依赖分析)
7. [性能考虑](#性能考虑)
8. [故障排除指南](#故障排除指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
Quest是Qoder Desktop的“自主委派”独立视窗，面向长程、多步任务，将“定义目标、审查结果”的工作范式落地为可操作的三栏界面：左侧任务管理区、中间会话区、右侧功能区。它既支持Agent模式的单智能体端到端交付，也支持Experts模式的多智能体并行协同，贯穿任务看板、进度追踪与产物审查的全流程。

## 项目结构
- 顶层概述明确了Editor与Quest两大主视图及其定位差异。
- Quest官方文档与Wiki实体页共同定义了其界面布局、模式与能力边界。
- Agent模式概念页阐述了单智能体的决策、工具使用与多文件编辑机制。
- 云Agent线程模型文档提供了多Agent编排的机制基础，支撑Experts模式的并行执行。
- Outcome/Rubric机制确保任务产出可量化、可验收，贯穿任务生命周期。
- Rules系统与知识引擎为Agent提供项目上下文与质量约束，保障一致性与可追溯性。

```mermaid
graph TB
Overview["产品概述<br/>Editor vs Quest"] --> QuestDoc["Quest工作台<br/>界面与模式"]
QuestDoc --> AgentMode["Agent模式<br/>单智能体执行"]
QuestDoc --> ExpertsMode["Experts模式<br/>多智能体协同"]
ExpertsMode --> MultiThread["多Agent线程模型<br/>Coordinator/Child"]
AgentMode --> Tools["工具与命令执行"]
AgentMode --> Review["产物审查与提交"]
QuestDoc --> Outcome["Outcome/Rubric<br/>验收标准"]
QuestDoc --> Rules["Rules<br/>项目规则注入"]
QuestDoc --> Knowledge["知识引擎<br/>Repo Wiki/记忆/卡片"]
```

**图表来源**
- [overview.md:1-24](file://raw/qoderdesktop/overview.md#L1-L24)
- [quest.md:1-56](file://raw/qoderdesktop/quest.md#L1-L56)
- [desktop-quest.md:1-53](file://wiki/qoderdesktop/entities/desktop-quest.md#L1-L53)
- [desktop-agent-mode.md:1-47](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md#L1-L47)
- [managed-agents-threading.md:1-58](file://wiki/cloud-agents/concepts/managed-agents-threading.md#L1-L58)
- [outcome-rubric.md:1-88](file://wiki/cloud-agents/concepts/outcome-rubric.md#L1-L88)
- [desktop-rules.md:1-38](file://wiki/qoderdesktop/entities/desktop-rules.md#L1-L38)
- [desktop-knowledge-engine.md:1-34](file://wiki/qoderdesktop/entities/desktop-knowledge-engine.md#L1-L34)

**章节来源**
- [overview.md:1-24](file://raw/qoderdesktop/overview.md#L1-L24)
- [quest.md:1-56](file://raw/qoderdesktop/quest.md#L1-L56)
- [desktop-quest.md:1-53](file://wiki/qoderdesktop/entities/desktop-quest.md#L1-L53)

## 核心组件
- 任务管理区（左侧三栏布局）：以工作区为组织单位，支持Pin/Fork/重命名/删除；任务状态包括Running/Action Required/Ready/Error；全局看板按Running/Waiting/Completed分类。
- 会话区（中间三栏布局）：完整对话记录与执行步骤实时展示；输入框支持@引用文件/符号、模型选择、语音输入、上下文压缩；提供变更概览入口与侧边定位能力。
- 功能区（右侧三栏布局）：概要（Progress/引用）、审查与提交（Diff/Git）、终端/文件树/浏览器/Spec/Supabase等工具面板。
- 平铺布局：支持拖拽拆分多窗格，并行处理多任务，布局跨会话保留。
- 拓展功能：知识中心（Repo Wiki/知识卡片/Memory）、插件市场、设置。

**章节来源**
- [quest.md:23-48](file://raw/qoderdesktop/quest.md#L23-L48)
- [desktop-quest.md:25-39](file://wiki/qoderdesktop/entities/desktop-quest.md#L25-L39)

## 架构总览
Quest作为独立视窗，将任务看板、进度追踪与产物审查整合在一个界面中。其核心在于：
- 任务模式在创建时确定，后续不可切换，保证执行策略一致。
- 三栏布局提供“看板—执行—工具”的闭环体验。
- Agent模式与Experts模式分别面向单智能体端到端交付与多智能体并行协同。
- Outcome/Rubric确保产出质量可量化；Rules与知识引擎提供上下文与约束；多Agent线程模型支撑复杂任务的并行编排。

```mermaid
graph TB
subgraph "界面层"
Tasks["任务管理区"]
Chat["会话区"]
Panel["功能区"]
end
subgraph "执行层"
Agent["Agent 模式"]
Experts["Experts 模式"]
Threads["多Agent线程模型"]
end
subgraph "质量与上下文"
Outcome["Outcome/Rubric"]
Rules["Rules"]
Knowledge["知识引擎"]
end
Tasks --> Chat
Chat --> Panel
Agent --> Chat
Experts --> Threads
Outcome --> Agent
Outcome --> Experts
Rules --> Agent
Rules --> Experts
Knowledge --> Agent
Knowledge --> Experts
```

**图表来源**
- [desktop-quest.md:7-39](file://wiki/qoderdesktop/entities/desktop-quest.md#L7-L39)
- [desktop-agent-mode.md:5-47](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md#L5-L47)
- [managed-agents-threading.md:3-58](file://wiki/cloud-agents/concepts/managed-agents-threading.md#L3-L58)
- [outcome-rubric.md:5-42](file://wiki/cloud-agents/concepts/outcome-rubric.md#L5-L42)
- [desktop-rules.md:5-38](file://wiki/qoderdesktop/entities/desktop-rules.md#L5-L38)
- [desktop-knowledge-engine.md:5-34](file://wiki/qoderdesktop/entities/desktop-knowledge-engine.md#L5-L34)

## 详细组件分析

### 组件A：任务看板与进度追踪
- 任务状态：Running/Action Required/Ready/Error，便于快速识别瓶颈与阻塞点。
- 全局看板：按Running/Waiting/Completed三列分类，支持多任务并行调度与统一界面统筹。
- 会话区实时展示执行步骤与对话记录，便于回溯与审计。
- 平铺布局：支持多窗格并行比对，跨会话保留布局，提升并行效率。

```mermaid
flowchart TD
Start(["进入Quest"]) --> CreateTask["创建任务并选择模式"]
CreateTask --> SetStatus["任务进入 Running/Waiting/Completed"]
SetStatus --> Monitor["看板监控状态变化"]
Monitor --> Inspect["会话区查看执行步骤与对话记录"]
Inspect --> Split["平铺布局并行处理多任务"]
Split --> End(["完成/继续迭代"])
```

**图表来源**
- [quest.md:25-42](file://raw/qoderdesktop/quest.md#L25-L42)
- [desktop-quest.md:29-39](file://wiki/qoderdesktop/entities/desktop-quest.md#L29-L39)

**章节来源**
- [quest.md:25-42](file://raw/qoderdesktop/quest.md#L25-L42)
- [desktop-quest.md:29-39](file://wiki/qoderdesktop/entities/desktop-quest.md#L29-L39)

### 组件B：Agent模式（单智能体执行）
- 自主决策与工具调度：项目级更改、计划制定、自动环境感知、文件读写/查询/错误排查、命令执行。
- 多文件编辑流程：正在生成→正在应用→已应用（支持逐处或批量接受/拒绝）。
- 多轮交互：合并先前更改并生成新变更；支持Revert回滚。
- 命令执行策略：默认每条命令前需确认；后台任务显示“在后台执行”指示器；可配置自动执行允许列表。

```mermaid
sequenceDiagram
participant U as "用户"
participant Q as "Quest界面"
participant A as "Agent"
participant T as "工具集"
participant FS as "文件系统"
U->>Q : "输入任务与上下文"
Q->>A : "启动Agent执行"
A->>T : "环境感知与工具发现"
A->>FS : "生成代码建议"
A->>Q : "展示执行步骤"
A->>FS : "应用代码建议"
Q->>U : "产物预览与审阅"
U->>Q : "接受/拒绝/补充说明"
Q->>A : "根据反馈迭代"
A-->>Q : "最终产物与日志"
```

**图表来源**
- [desktop-agent-mode.md:9-33](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md#L9-L33)
- [quest.md:30-34](file://raw/qoderdesktop/quest.md#L30-L34)

**章节来源**
- [desktop-agent-mode.md:9-33](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md#L9-L33)
- [quest.md:30-34](file://raw/qoderdesktop/quest.md#L30-L34)

### 组件C：Experts模式（多智能体协同）
- 多Agent并行/串行委派：Coordinator将子任务委派给Child Agent，Child在独立Session Thread中执行。
- 控制工具：create_agent/send_to_agent/list_agents等异步/同步工具；Child通过send_to_parent回报结果。
- 适用场景：全栈开发、技术调研、疑难修复等复杂任务。

```mermaid
sequenceDiagram
participant C as "Coordinator"
participant S as "Session Thread"
participant X as "Child Agent"
participant P as "Parent/Coordinator"
C->>S : "create_agent 初始化子任务"
S->>X : "分配具体子任务"
X->>S : "执行并阶段性汇报"
S-->>P : "send_to_parent 结果"
P->>P : "汇总与下一步决策"
```

**图表来源**
- [managed-agents-threading.md:3-58](file://wiki/cloud-agents/concepts/managed-agents-threading.md#L3-L58)

**章节来源**
- [managed-agents-threading.md:17-58](file://wiki/cloud-agents/concepts/managed-agents-threading.md#L17-L58)

### 组件D：产物审查与提交
- 审查与提交：Diff视图、文件拒绝、Git Commit/Push/PR。
- 终端/文件树/浏览器/Spec/Supabase等工具面板辅助验证与交付。
- 与知识引擎协同：Repo Wiki/知识卡片/Memory沉淀项目经验，减少重复劳动。

```mermaid
flowchart TD
Gen["生成产物"] --> Diff["Diff视图审阅"]
Diff --> Approve{"接受/拒绝?"}
Approve --> |接受| Git["Git提交/推送/发起PR"]
Approve --> |拒绝| Revise["拒绝并回退/修正"]
Revise --> Gen
Git --> Done["完成交付"]
```

**图表来源**
- [quest.md:35-38](file://raw/qoderdesktop/quest.md#L35-L38)
- [desktop-knowledge-engine.md:17-24](file://wiki/qoderdesktop/entities/desktop-knowledge-engine.md#L17-L24)

**章节来源**
- [quest.md:35-38](file://raw/qoderdesktop/quest.md#L35-L38)
- [desktop-knowledge-engine.md:17-24](file://wiki/qoderdesktop/entities/desktop-knowledge-engine.md#L17-L24)

### 组件E：Outcome/Rubric与质量控制
- 通过user.define_outcome事件向Session发送Rubric（成功标准），驱动Agent按标准逐项检查并迭代。
- Rubric编写原则：编号列表、可测量、前置发送、控制长度、拆分复杂度。
- 典型Rubric示例：代码审查、报告生成等。

```mermaid
flowchart TD
Define["定义Outcome/Rubric"] --> Send["发送到Session"]
Send --> Agent["Agent按Rubric执行"]
Agent --> Verify{"是否满足验收条件?"}
Verify --> |否| Iterate["迭代改进"]
Iterate --> Agent
Verify --> |是| Deliver["交付产物"]
```

**图表来源**
- [outcomes.md:1-40](file://raw/cloud-agents/outcomes.md#L1-L40)
- [outcome-rubric.md:17-52](file://wiki/cloud-agents/concepts/outcome-rubric.md#L17-L52)

**章节来源**
- [outcomes.md:17-32](file://raw/cloud-agents/outcomes.md#L17-L32)
- [outcome-rubric.md:33-52](file://wiki/cloud-agents/concepts/outcome-rubric.md#L33-L52)

### 组件F：Rules与知识引擎
- Rules：项目级规则注入，四种类型（手动引入/模型决策/始终生效/指定文件生效），自动识别AGENTS.md并应用，支持版本控制与团队共享。
- 知识引擎：Repo Wiki/知识卡片/对话记忆三类知识自动沉淀，减少重复解释与Credit消耗，提升Agent精度。

```mermaid
graph LR
Rules[".qoder/rules/ 与 AGENTS.md"] --> Inject["注入到Agent提示词"]
Knowledge["Repo Wiki/知识卡片/Memory"] --> Inject
Inject --> Agent["Agent执行"]
```

**图表来源**
- [desktop-rules.md:5-38](file://wiki/qoderdesktop/entities/desktop-rules.md#L5-L38)
- [desktop-knowledge-engine.md:9-34](file://wiki/qoderdesktop/entities/desktop-knowledge-engine.md#L9-L34)

**章节来源**
- [desktop-rules.md:5-38](file://wiki/qoderdesktop/entities/desktop-rules.md#L5-L38)
- [desktop-knowledge-engine.md:9-34](file://wiki/qoderdesktop/entities/desktop-knowledge-engine.md#L9-L34)

### 组件G：不同任务类型的配置示例与最佳实践
- 对话任务：直接聊天派活，支持随时追问、打断、审批操作、切换模型、查看思考过程与产物。
- 自动任务：周期性或事件驱动，配置任务名/描述、AI模型、工作目录、触发方式、最大次数/截止日期，支持暂停/启用、立即运行测试、查看历史。
- 群组任务：多Waker协作，Leader Waker协调成员、汇总结果，适合跨角色复杂任务。
- 电脑操控：在图形界面中完成无API应用操作，适用于GUI验证、跨应用工作流，需授权与谨慎使用。

**章节来源**
- [task-types.md:11-53](file://wiki/qoderwake/concepts/task-types.md#L11-L53)
- [qw-computer-use.md:9-46](file://wiki/qoderwork/concepts/qw-computer-use.md#L9-L46)

## 依赖分析
- 组件耦合与内聚：Quest界面层与执行层（Agent/Experts）松耦合，通过Outcome/Rubric与Rules形成横切质量控制；与知识引擎形成上下文增强。
- 直接与间接依赖：Agent模式依赖工具集与命令执行策略；Experts模式依赖多Agent线程模型；质量控制依赖Outcome/Rubric；上下文依赖Rules与知识引擎。
- 外部依赖与集成点：MCP工具集成、Supabase面板、浏览器/终端等外部工具与服务。
- 潜在循环依赖：文档中未见循环依赖迹象；多Agent线程模型通过控制工具避免环形依赖。

```mermaid
graph TB
QuestUI["Quest界面"] --> AgentExec["Agent执行"]
QuestUI --> ExpertsExec["Experts执行"]
AgentExec --> Tools["工具集"]
ExpertsExec --> Threads["多Agent线程模型"]
Quality["Outcome/Rubric"] --> AgentExec
Quality --> ExpertsExec
Context["Rules/知识引擎"] --> AgentExec
Context --> ExpertsExec
External["MCP/Supabase/浏览器/终端"] --> QuestUI
```

**图表来源**
- [desktop-quest.md:7-39](file://wiki/qoderdesktop/entities/desktop-quest.md#L7-L39)
- [desktop-agent-mode.md:5-47](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md#L5-L47)
- [managed-agents-threading.md:3-58](file://wiki/cloud-agents/concepts/managed-agents-threading.md#L3-L58)
- [outcome-rubric.md:5-42](file://wiki/cloud-agents/concepts/outcome-rubric.md#L5-L42)
- [desktop-rules.md:5-38](file://wiki/qoderdesktop/entities/desktop-rules.md#L5-L38)
- [desktop-knowledge-engine.md:5-34](file://wiki/qoderdesktop/entities/desktop-knowledge-engine.md#L5-L34)

**章节来源**
- [desktop-quest.md:7-39](file://wiki/qoderdesktop/entities/desktop-quest.md#L7-L39)
- [desktop-agent-mode.md:5-47](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md#L5-L47)
- [managed-agents-threading.md:3-58](file://wiki/cloud-agents/concepts/managed-agents-threading.md#L3-L58)
- [outcome-rubric.md:5-42](file://wiki/cloud-agents/concepts/outcome-rubric.md#L5-L42)
- [desktop-rules.md:5-38](file://wiki/qoderdesktop/entities/desktop-rules.md#L5-L38)
- [desktop-knowledge-engine.md:5-34](file://wiki/qoderdesktop/entities/desktop-knowledge-engine.md#L5-L34)

## 性能考虑
- 多任务并行调度：通过三栏布局与平铺布局提升并行效率，跨会话保留布局减少切换成本。
- 命令执行策略：默认每条命令前确认，后台任务明确指示，减少误操作与资源浪费。
- 工具使用与环境感知：自动检测框架/技术栈/错误信息，减少手工配置与试错时间。
- 知识与记忆沉淀：Repo Wiki/知识卡片/Memory持续沉淀，降低重复劳动与上下文重建成本。
- 电脑操控策略：默认每次询问，兼顾安全性与可控性；在GUI场景中注意截屏分析带来的性能损耗。

[本节为通用性能讨论，不直接分析具体文件]

## 故障排除指南
- 任务开始后不能切换模式：模式在创建时确定，后续不可切换，需在任务规划阶段明确模式。
- 编辑消息会触发工作区文件回滚：在会话中编辑消息可能回滚文件更改，应谨慎修改已应用的产物。
- 命令执行：若出现意外命令执行，检查自动执行允许列表与后台任务指示器。
- Outcome/Rubric：Rubric过模糊导致过度迭代或忽略条件，应使用编号列表与可测量条件，并控制长度。
- Rules冲突：.qoder/rules优先于AGENTS.md，冲突时以规则为准。

**章节来源**
- [quest.md:50-54](file://raw/qoderdesktop/quest.md#L50-L54)
- [desktop-agent-mode.md:29-33](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md#L29-L33)
- [outcome-rubric.md:71-78](file://wiki/cloud-agents/concepts/outcome-rubric.md#L71-L78)
- [desktop-rules.md:18-22](file://wiki/qoderdesktop/entities/desktop-rules.md#L18-L22)

## 结论
Quest任务视图为长程、多步任务提供了“定义目标、审查结果”的完整闭环：通过三栏布局实现任务看板、进度追踪与产物审查的统一；通过Agent模式与Experts模式分别满足单智能体端到端交付与多智能体并行协同的需求；借助Outcome/Rubric、Rules与知识引擎，确保产出质量与上下文一致性；通过平铺布局与工具面板提升并行效率与交付质量。结合不同任务类型的配置示例与最佳实践，可显著提升任务管理效率与成功率。

[本节为总结性内容，不直接分析具体文件]

## 附录
- 快速开始：下载→登录→打开项目→体验NEXT/行间会话/Ask/Agent/Quest，5分钟上手Qoder Desktop。
- 任务入口：NEXT、行间会话、Ask/Agent、Quest（在Editor右上角打开）。

**章节来源**
- [desktop-quickstart.md:9-31](file://wiki/qoderdesktop/guides/desktop-quickstart.md#L9-L31)