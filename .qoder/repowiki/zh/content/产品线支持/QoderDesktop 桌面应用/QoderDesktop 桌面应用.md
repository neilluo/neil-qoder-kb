# QoderDesktop 桌面应用

<cite>
**本文档引用的文件**
- [产品概述](file://raw/qoderdesktop/overview.md)
- [Agent 模式](file://raw/qoderdesktop/agent-mode.md)
- [编辑器概览](file://raw/qoderdesktop/editor.md)
- [快速开始](file://raw/qoderdesktop/quick-start.md)
- [Quest 工作台](file://raw/qoderdesktop/quest.md)
- [桌面 Agent 模式](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md)
- [Rules 规则系统](file://wiki/qoderdesktop/entities/desktop-rules.md)
- [桌面快速开始](file://wiki/qoderdesktop/guides/desktop-quickstart.md)
- [Cloud Agents 概览](file://raw/cloud-agents/overview.md)
- [Memory Store 持久化记忆](file://raw/cloud-agents/memory-stores.md)
- [Vaults 密钥管理](file://raw/cloud-agents/vaults.md)
- [知识库架构](file://SKILL.md)
- [知识库同步脚本](file://scripts/sync-docs.sh)
</cite>

## 目录
1. [简介](#简介)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖关系分析](#依赖关系分析)
7. [性能考虑](#性能考虑)
8. [故障排除指南](#故障排除指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
QoderDesktop 是一款面向真实软件开发的 Agentic 编码平台，将增强上下文工程与智能体无缝结合，帮助开发者在代码库中系统化推进任务。它提供 Editor 与 Quest 两大主工作视图，支持 NEXT 代码建议、行间会话、Ask/Agent 模式、多文件编辑、任务委派与多智能体协同，并通过知识引擎、规则系统与云端服务实现知识沉淀与工作流自动化。

## 项目结构
该知识库采用三层架构：
- raw：从官网同步的不可变原始文档镜像
- wiki：LLM 编译维护的结构化知识（交叉引用、综合分析）
- SCHEMA：Wiki 维护规则（给 LLM 的操作手册）

```mermaid
graph TB
subgraph "三层架构"
RAW["raw/ 原始文档镜像<br/>Cloud Agents/QoderWake/QoderWork"]
WIKI["wiki/ 结构化知识<br/>entities/concepts/guides/comparisons"]
SCHEMA["SCHEMA.md 维护规则<br/>操作手册与质量标准"]
end
RAW --> WIKI
WIKI --> SCHEMA
```

**图表来源**
- [知识库架构:10-16](file://SKILL.md#L10-L16)

**章节来源**
- [知识库架构:10-26](file://SKILL.md#L10-L26)

## 核心组件
- Editor：IDE 内的 AI 工作区，支持 NEXT 代码建议、行间会话与右侧会话（Ask/Agent）。
- Quest：面向 Agent-first 的独立视窗，支持多任务并行调度与多智能体专家协同。
- Agent 模式：具备自我决策、环境感知与工具调度能力，支持多文件编辑与命令执行。
- Rules 规则系统：为项目配置专属规则，将编码标准注入 AI 提示词，引导 Agent 输出符合项目规范。
- 知识引擎：沉淀项目知识、任务经验与上下文记忆，支撑任务执行与结果审查。
- 云端服务：通过 Cloud Agents 平台提供托管运行环境、Memory Store、Vaults 等能力。

**章节来源**
- [产品概述:5-12](file://raw/qoderdesktop/overview.md#L5-L12)
- [编辑器概览:3-16](file://raw/qoderdesktop/editor.md#L3-L16)
- [Quest 工作台:3-13](file://raw/qoderdesktop/quest.md#L3-L13)
- [Rules 规则系统:3-7](file://wiki/qoderdesktop/entities/desktop-rules.md#L3-L7)

## 架构总览
QoderDesktop 的桌面应用与云端服务协同工作，形成「本地智能体 + 云端资源」的混合架构。本地负责交互与任务编排，云端提供托管运行环境、持久化记忆与安全凭证管理。

```mermaid
graph TB
subgraph "本地桌面"
EDITOR["Editor 编辑器"]
QUEST["Quest 工作台"]
AGENT_MODE["Agent 模式"]
RULES["Rules 规则系统"]
KNOWLEDGE["知识引擎"]
end
subgraph "云端服务"
CLOUD_AGENTS["Cloud Agents 平台"]
MEMORY_STORE["Memory Store 持久化记忆"]
VAULTS["Vaults 密钥管理"]
end
EDITOR --> AGENT_MODE
QUEST --> AGENT_MODE
AGENT_MODE --> CLOUD_AGENTS
AGENT_MODE --> MEMORY_STORE
AGENT_MODE --> VAULTS
RULES --> AGENT_MODE
KNOWLEDGE --> AGENT_MODE
```

**图表来源**
- [Cloud Agents 概览:1-5](file://raw/cloud-agents/overview.md#L1-L5)
- [Memory Store 持久化记忆:1-4](file://raw/cloud-agents/memory-stores.md#L1-L4)
- [Vaults 密钥管理:1-4](file://raw/cloud-agents/vaults.md#L1-L4)

## 详细组件分析

### 编辑器（Editor）功能
- 智能会话面板：支持 Ask（问答模式）与 Agent（自主编码模式），可查看聊天历史，打开独立窗口进行多任务并行。
- NEXT 代码建议：根据光标位置与上下文生成下一段代码，按 Tab 快速采纳。
- 行为推荐卡片：任务完成后展示 Review Code Changes、Run Feature Test、AI Suggestion 等推荐动作。
- 快捷键与交互：⌘L/Ctrl+L 打开右侧会话，⌥P/Alt+P 唤出 NEXT，⌘I/Ctrl+I 打开行间会话。

```mermaid
sequenceDiagram
participant Dev as "开发者"
participant Editor as "Editor"
participant Agent as "Agent 模式"
participant Cloud as "Cloud Agents"
Dev->>Editor : "输入需求/代码片段"
Editor->>Editor : "生成 NEXT 建议"
Dev->>Editor : "打开会话面板"
Editor->>Agent : "切换到 Agent 模式"
Agent->>Cloud : "启动 Session 并请求工具调用"
Cloud-->>Agent : "返回执行结果/事件流"
Agent-->>Editor : "展示代码变更与建议"
Editor-->>Dev : "采纳/拒绝并继续迭代"
```

**图表来源**
- [编辑器概览:3-16](file://raw/qoderdesktop/editor.md#L3-L16)
- [Cloud Agents 概览:16-22](file://raw/cloud-agents/overview.md#L16-L22)

**章节来源**
- [编辑器概览:3-39](file://raw/qoderdesktop/editor.md#L3-L39)

### Agent 模式（桌面）
- 核心能力：项目级更改、计划制定、自动环境感知、工具使用、命令执行。
- 多文件编辑流程：正在生成 → 正在应用 → 已应用（支持逐处或批量审阅）。
- 多轮交互：合并先前更改并生成新变更，支持 Revert 回滚。
- 命令执行策略：默认每条命令前需确认，后台任务显示指示器，可配置自动执行允许列表。
- MCP 工具集成：支持与 MCP 服务集成，一键安装第三方应用市场工具。

```mermaid
flowchart TD
Start(["开始任务"]) --> Plan["生成分步计划"]
Plan --> Gen["正在生成代码建议"]
Gen --> Apply["正在应用到文件"]
Apply --> Review["已应用等待审阅"]
Review --> Accept{"接受/拒绝变更"}
Accept --> |接受| NextStep["继续下一步"]
Accept --> |拒绝| Modify["调整建议并重新生成"]
Modify --> Gen
NextStep --> Done(["完成"])
Review --> Revert["回滚全部变更"]
Revert --> Start
```

**图表来源**
- [Agent 模式:19-35](file://raw/qoderdesktop/agent-mode.md#L19-L35)
- [桌面 Agent 模式:19-37](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md#L19-L37)

**章节来源**
- [Agent 模式:5-46](file://raw/qoderdesktop/agent-mode.md#L5-L46)
- [桌面 Agent 模式:9-37](file://wiki/qoderdesktop/concepts/desktop-agent-mode.md#L9-L37)

### Quest 工作台（任务视图）
- 两种模式：Agent 模式（单智能体端到端交付）与 Experts 模式（多智能体协同并行）。
- 三栏布局：左侧任务管理区（状态与全局看板）、中间会话区（对话记录与执行步骤）、右侧功能区（概要、审查与提交、终端/浏览器/Spec/Supabase）。
- 拓展功能：知识中心（Repo Wiki + 知识卡片 + Memory）、插件市场、设置。
- 注意事项：任务开始后不可切换模式，编辑消息会触发工作区文件回滚。

```mermaid
graph LR
Left["左侧：任务管理区<br/>Running/Action Required/Ready/Error"]
Middle["中间：会话区<br/>对话记录/执行步骤/@引用/模型选择"]
Right["右侧：功能区<br/>概要/审查与提交/终端/浏览器/Spec/Supabase"]
Left --> Middle
Middle --> Right
```

**图表来源**
- [Quest 工作台:23-48](file://raw/qoderdesktop/quest.md#L23-L48)

**章节来源**
- [Quest 工作台:1-56](file://raw/qoderdesktop/quest.md#L1-L56)
- [桌面快速开始:23-31](file://wiki/qoderdesktop/guides/desktop-quickstart.md#L23-L31)

### 规则系统（Rules）
- 规则存放于项目根目录的 .qoder/rules，仅对当前项目生效，支持版本控制与团队共享。
- 四种规则类型：手动引入、模型决策、始终生效、指定文件生效。
- AGENTS.md 兼容性：自动识别并应用其中规则，优先级为 .qoder/rules > AGENTS.md。
- 最佳实践：保持简洁聚焦、使用 Markdown 结构化、包含良好示例、迭代优化。

```mermaid
classDiagram
class Rules {
+手动引入
+模型决策
+始终生效
+指定文件生效
+AGENTS.md兼容
+字符上限 : 100,000
}
class Project {
+项目根目录
+.qoder/rules
+AGENTS.md
}
Rules --> Project : "仅对当前项目生效"
```

**图表来源**
- [Rules 规则系统:7-22](file://wiki/qoderdesktop/entities/desktop-rules.md#L7-L22)

**章节来源**
- [Rules 规则系统:1-38](file://wiki/qoderdesktop/entities/desktop-rules.md#L1-L38)

### 知识引擎
- 概念：通过 Repo Wiki、知识卡片与 Memory 持久化项目知识与任务经验。
- 作用：为 Agent 执行提供上下文记忆，支持任务审查与结果验证。
- 与 Memory Store 的关系：Memory Store 提供跨 Session 的持久化记忆，知识引擎在本地与云端协同使用。

```mermaid
graph TB
KNOWLEDGE["知识引擎"]
REPO_WIKI["Repo Wiki"]
CARDS["知识卡片"]
MEMORY["Memory 持久化记忆"]
KNOWLEDGE --> REPO_WIKI
KNOWLEDGE --> CARDS
KNOWLEDGE --> MEMORY
```

**图表来源**
- [Quest 工作台:46-47](file://raw/qoderdesktop/quest.md#L46-L47)
- [Memory Store 持久化记忆:1-4](file://raw/cloud-agents/memory-stores.md#L1-L4)

**章节来源**
- [Quest 工作台:46-47](file://raw/qoderdesktop/quest.md#L46-L47)

### 云端服务与本地数据管理
- Cloud Agents：提供托管运行环境，支持事件流（SSE）与会话生命周期管理。
- Memory Store：跨 Session 的持久化记忆仓库，支持 Entry 版本控制与沙箱挂载。
- Vaults：安全存储凭据并注入到 Agent Session，支持静态 Bearer Token。
- 知识库同步：通过脚本每日从官网拉取最新文档到 raw，并触发 LLM Ingest 更新 wiki。

```mermaid
sequenceDiagram
participant Sync as "同步脚本"
participant Web as "官网 docs.qoder.com"
participant Raw as "raw/ 原始文档"
participant Ingest as "qodercli Ingest"
participant Wiki as "wiki/ 结构化知识"
Sync->>Web : "拉取最新文档"
Web-->>Sync : "返回文档内容"
Sync->>Raw : "写入/更新本地文件"
Sync->>Ingest : "触发 LLM 编译"
Ingest->>Wiki : "更新结构化知识"
```

**图表来源**
- [知识库同步脚本:1-132](file://scripts/sync-docs.sh#L1-L132)
- [知识库架构:10-16](file://SKILL.md#L10-L16)

**章节来源**
- [Cloud Agents 概览:1-5](file://raw/cloud-agents/overview.md#L1-L5)
- [Memory Store 持久化记忆:1-86](file://raw/cloud-agents/memory-stores.md#L1-L86)
- [Vaults 密钥管理:1-61](file://raw/cloud-agents/vaults.md#L1-L61)
- [知识库同步脚本:1-132](file://scripts/sync-docs.sh#L1-L132)

## 依赖关系分析
- 组件耦合：Editor 与 Quest 共享 Agent 模式引擎；Rules 与知识引擎共同影响 Agent 的行为与输出。
- 外部依赖：Cloud Agents 提供托管运行环境与事件流；Memory Store 与 Vaults 提供持久化记忆与安全凭证。
- 同步机制：raw → wiki → SCHEMA 的三层流转，确保知识的时效性与一致性。

```mermaid
graph TB
EDITOR["Editor"] --> AGENT["Agent 模式"]
QUEST["Quest"] --> AGENT
AGENT --> RULES["Rules"]
AGENT --> KNOWLEDGE["知识引擎"]
AGENT --> CLOUD["Cloud Agents"]
CLOUD --> MEMORY["Memory Store"]
CLOUD --> VAULTS["Vaults"]
```

**图表来源**
- [产品概述:5-12](file://raw/qoderdesktop/overview.md#L5-L12)
- [Cloud Agents 概览:1-5](file://raw/cloud-agents/overview.md#L1-L5)

**章节来源**
- [产品概述:5-12](file://raw/qoderdesktop/overview.md#L5-L12)

## 性能考虑
- 会话与任务规模：Editor 适合短时交互与快速迭代；Quest 适合长程、多步任务，建议合理拆分任务以提升并行效率。
- 工具与命令：默认每条命令前需确认，避免高风险操作；可在设置中配置自动执行允许列表，平衡安全与效率。
- 知识与规则：Rules 与知识引擎有助于减少重复劳动，但需控制规则长度与复杂度，避免影响推理性能。
- 云端资源：Memory Store 与 Vaults 的频繁读写可能产生延迟，建议合理组织 Entry 结构与缓存策略。

## 故障排除指南
- 会话无法启动：检查 PAT 有效性与授权头设置，确认 Cloud Agents 平台连通性。
- 记忆数据异常：使用 OCC 版本控制更新 Entry，避免并发覆盖；检查沙箱挂载路径是否正确。
- 凭证泄露：立即删除 Credential 并在第三方平台吊销 Token，重新创建安全凭证。
- 知识库不同步：检查同步脚本执行日志，确认网络连通与权限配置；必要时手动触发 Ingest 更新。

**章节来源**
- [Cloud Agents 概览:49-57](file://raw/cloud-agents/overview.md#L49-L57)
- [Memory Store 持久化记忆:51-61](file://raw/cloud-agents/memory-stores.md#L51-L61)
- [Vaults 密钥管理:53-60](file://raw/cloud-agents/vaults.md#L53-L60)
- [知识库同步脚本:1-132](file://scripts/sync-docs.sh#L1-L132)

## 结论
QoderDesktop 将本地交互体验与云端托管能力有机结合，通过 Editor 与 Quest 提供双模工作流，借助 Agent 模式实现端到端任务交付，配合 Rules 与知识引擎确保项目规范与知识沉淀。依托 Cloud Agents、Memory Store 与 Vaults，实现安全、稳定、可扩展的智能体工作流。

## 附录

### 快速开始指南
- 下载安装：从官网下载安装程序，双击启动 Qoder IDE。
- 登录：右上角用户图标登录，支持注册、Google、GitHub 账号。
- 打开项目：本地项目使用 ⌘O/Ctrl+O；克隆仓库通过 Clone repo。
- 四大入口：NEXT（⌥P 唤出/Tab 采纳）、行间会话（⌘I/Ctrl+I）、Ask/Agent（⌘L/Ctrl+L）、Quest（右上角打开）。

**章节来源**
- [快速开始:7-40](file://raw/qoderdesktop/quick-start.md#L7-L40)
- [桌面快速开始:11-31](file://wiki/qoderdesktop/guides/desktop-quickstart.md#L11-L31)

### 工作流优化建议
- 使用 Editor 进行日常编码与即时问答，利用 NEXT 与行间会话提升效率。
- 将长程、多步任务交由 Quest 的 Agent/Experts 模式执行，统一看板与进度追踪。
- 通过 Rules 注入项目规范，减少返工；利用知识引擎沉淀最佳实践。
- 合理配置 Memory Store 与 Vaults，确保知识与凭证的安全与可维护性。