# Cloud Agents 云代理

<cite>
**本文引用的文件**
- [概览](file://raw/cloud-agents/overview.md)
- [快速开始](file://raw/cloud-agents/quickstart.md)
- [定义 Agent](file://raw/cloud-agents/define-agent.md)
- [容器参考](file://raw/cloud-agents/container-reference.md)
- [持久化记忆](file://raw/cloud-agents/memory-stores.md)
- [权限策略](file://raw/cloud-agents/permission-policies.md)
- [启动 Session](file://raw/cloud-agents/sessions.md)
- [Session 事件流](file://raw/cloud-agents/events-stream.md)
- [技能](file://raw/cloud-agents/skills.md)
- [定义 Outcomes](file://raw/cloud-agents/outcomes.md)
- [Vaults（密钥管理）](file://raw/cloud-agents/vaults.md)
- [文件上传与挂载](file://raw/cloud-agents/files.md)
- [Managed Agents](file://raw/cloud-agents/managed-agents.md)
- [云端环境配置](file://raw/cloud-agents/environments.md)
- [Session 状态机](file://wiki/cloud-agents/concepts/session-lifecycle.md)
- [容器沙箱](file://wiki/cloud-agents/concepts/container-sandbox.md)
- [权限模型](file://wiki/cloud-agents/concepts/permission-model.md)
- [SSE 事件流](file://wiki/cloud-agents/concepts/sse-event-stream.md)
</cite>

## 目录
1. [简介](#简介)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖关系分析](#依赖关系分析)
7. [性能考量](#性能考量)
8. [故障排除指南](#故障排除指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
Cloud Agents 是一款全托管的 AI Agent 运行平台，提供可在云端沙箱中稳定运行的 Agent 能力。开发者无需自建 agent loop、管理工具执行沙箱或处理长连接，只需通过 API 定义 Agent、创建 Environment、启动 Session，即可在云端执行复杂任务并实时接收事件流。

- 核心概念：Agent、Environment、Session、Event
- 工作流程：定义 Agent → 配置 Environment → 启动 Session → 发消息 + 收事件
- 适用场景：长时间异步任务、API 集成、批量处理、定时任务
- 认证方式：Bearer Token（PAT）
- 分页机制：游标分页（first_id/last_id/has_more）

**章节来源**
- [概览:1-84](file://raw/cloud-agents/overview.md#L1-L84)

## 项目结构
该仓库围绕 Cloud Agents 的核心能力组织内容，分为“原始文档”和“维基概念”两大块：
- 原始文档（raw/cloud-agents）：官方使用文档，覆盖 Agent 定义、容器沙箱、内存存储、权限策略、Session 生命周期、事件流、技能、Outcomes、Vaults、文件、Managed Agents、环境配置等
- 维基概念（wiki/cloud-agents/concepts）：对核心概念进行深入阐述，如 Session 状态机、容器沙箱、权限模型、SSE 事件流等

```mermaid
graph TB
subgraph "原始文档"
O["概览"]
Q["快速开始"]
DA["定义 Agent"]
ER["云端环境配置"]
SESS["启动 Session"]
ES["Session 事件流"]
CT["容器参考"]
MS["持久化记忆"]
PP["权限策略"]
SK["技能"]
OUT["定义 Outcomes"]
VF["Vaults密钥管理"]
FL["文件上传与挂载"]
MA["Managed Agents"]
end
subgraph "维基概念"
SL["Session 状态机"]
CS["容器沙箱"]
PM["权限模型"]
SSE["SSE 事件流"]
end
O --> Q
Q --> DA
DA --> ER
ER --> SESS
SESS --> ES
SESS --> MS
SESS --> VF
SESS --> FL
DA --> SK
DA --> PP
SESS --> OUT
MA --> SESS
CT --> SESS
PM --> PP
SSE --> ES
```

**图表来源**
- [概览:1-84](file://raw/cloud-agents/overview.md#L1-L84)
- [快速开始:1-129](file://raw/cloud-agents/quickstart.md#L1-L129)
- [定义 Agent:1-121](file://raw/cloud-agents/define-agent.md#L1-L121)
- [云端环境配置:1-98](file://raw/cloud-agents/environments.md#L1-L98)
- [启动 Session:1-109](file://raw/cloud-agents/sessions.md#L1-L109)
- [Session 事件流:1-83](file://raw/cloud-agents/events-stream.md#L1-L83)
- [容器参考:1-83](file://raw/cloud-agents/container-reference.md#L1-L83)
- [持久化记忆:1-86](file://raw/cloud-agents/memory-stores.md#L1-L86)
- [权限策略:1-90](file://raw/cloud-agents/permission-policies.md#L1-L90)
- [技能:1-66](file://raw/cloud-agents/skills.md#L1-L66)
- [定义 Outcomes:1-40](file://raw/cloud-agents/outcomes.md#L1-L40)
- [Vaults（密钥管理）:1-61](file://raw/cloud-agents/vaults.md#L1-L61)
- [文件上传与挂载:1-60](file://raw/cloud-agents/files.md#L1-L60)
- [Managed Agents:1-73](file://raw/cloud-agents/managed-agents.md#L1-L73)
- [Session 状态机:1-65](file://wiki/cloud-agents/concepts/session-lifecycle.md#L1-L65)
- [容器沙箱:1-86](file://wiki/cloud-agents/concepts/container-sandbox.md#L1-L86)
- [权限模型:1-81](file://wiki/cloud-agents/concepts/permission-model.md#L1-L81)
- [SSE 事件流:1-63](file://wiki/cloud-agents/concepts/sse-event-stream.md#L1-L63)

**章节来源**
- [概览:1-84](file://raw/cloud-agents/overview.md#L1-L84)
- [快速开始:1-129](file://raw/cloud-agents/quickstart.md#L1-L129)

## 核心组件
- Agent：可复用的配置模板，包含模型、system prompt、工具集、Skills、MCP 服务器等
- Environment：容器环境模板，定义操作系统、网络策略、预装依赖
- Session：一次具体的对话/任务执行实例，绑定 Agent 与 Environment
- Event：Session 中产生的实时事件流，涵盖状态、思考、消息、工具调用等
- Memory Store：跨 Session 的持久化记忆，支持多 Entry、乐观并发控制
- Skills：领域专业知识模块，以 zip 包形式上传并关联到 Agent
- Outcomes：Rubric 成功标准，指导 Agent 迭代工作
- Vaults：密钥管理，安全注入到 Session
- Files：文件上传、挂载与下载，区分 purpose 与可下载性
- Managed Agents：Coordinator/Child 线程编排，支持并行/串行委派

**章节来源**
- [定义 Agent:1-121](file://raw/cloud-agents/define-agent.md#L1-L121)
- [云端环境配置:1-98](file://raw/cloud-agents/environments.md#L1-L98)
- [启动 Session:1-109](file://raw/cloud-agents/sessions.md#L1-L109)
- [Session 事件流:1-83](file://raw/cloud-agents/events-stream.md#L1-L83)
- [持久化记忆:1-86](file://raw/cloud-agents/memory-stores.md#L1-L86)
- [技能:1-66](file://raw/cloud-agents/skills.md#L1-L66)
- [定义 Outcomes:1-40](file://raw/cloud-agents/outcomes.md#L1-L40)
- [Vaults（密钥管理）:1-61](file://raw/cloud-agents/vaults.md#L1-L61)
- [文件上传与挂载:1-60](file://raw/cloud-agents/files.md#L1-L60)
- [Managed Agents:1-73](file://raw/cloud-agents/managed-agents.md#L1-L73)

## 架构总览
Cloud Agents 的整体架构围绕“Agent + Environment + Session + Event Stream”的闭环展开。Agent 作为能力模板，Environment 提供隔离的容器沙箱，Session 将二者结合并承载任务执行，SSE 事件流贯穿整个生命周期，提供实时反馈与控制点。

```mermaid
graph TB
Client["客户端"]
API["Cloud Agents API"]
Agent["Agent配置模板"]
Env["Environment容器模板"]
Sess["Session执行实例"]
SSE["SSE 事件流"]
Mem["Memory Store持久化记忆"]
Vault["Vault密钥管理"]
File["Files文件"]
Client --> API
API --> Agent
API --> Env
API --> Sess
Sess --> SSE
Sess --> Mem
Sess --> Vault
Sess --> File
Client <- --> SSE
```

**图表来源**
- [概览:1-84](file://raw/cloud-agents/overview.md#L1-L84)
- [定义 Agent:1-121](file://raw/cloud-agents/define-agent.md#L1-L121)
- [云端环境配置:1-98](file://raw/cloud-agents/environments.md#L1-L98)
- [启动 Session:1-109](file://raw/cloud-agents/sessions.md#L1-L109)
- [Session 事件流:1-83](file://raw/cloud-agents/events-stream.md#L1-L83)
- [持久化记忆:1-86](file://raw/cloud-agents/memory-stores.md#L1-L86)
- [Vaults（密钥管理）:1-61](file://raw/cloud-agents/vaults.md#L1-L61)
- [文件上传与挂载:1-60](file://raw/cloud-agents/files.md#L1-L60)

## 详细组件分析

### Agent 定义与版本控制
- 核心要素：模型、system 提示词、工具集、Skills、MCP 服务器、metadata
- 版本控制：采用乐观并发控制（OCC），更新必须携带当前 version，冲突时需拉取最新 version 后重试
- 最佳实践：命名规范、提示词精炼、最小工具集、善用 metadata、生产锁版本

```mermaid
flowchart TD
Start(["开始"]) --> Create["创建 Agent携带 name/model/system/tools/skills"]
Create --> Created{"返回 201？"}
Created --> |是| List["分页查询 Agent 列表"]
Created --> |否| Fix["修正请求体校验 model/tools 格式"]
Fix --> Create
List --> Update["携带当前 version 执行 PUT 更新"]
Update --> Updated{"返回 200？"}
Updated --> |是| NextVer["version 自动 +1"]
Updated --> |否| Conflict["处理 409 冲突：GET 最新 version 合并后重试"]
NextVer --> Done(["完成"])
```

**图表来源**
- [定义 Agent:1-121](file://raw/cloud-agents/define-agent.md#L1-L121)

**章节来源**
- [定义 Agent:1-121](file://raw/cloud-agents/define-agent.md#L1-L121)

### 容器沙箱与环境配置
- 操作系统：Ubuntu 22.04 LTS（x86_64），内核 5.10.134
- 预装工具：系统工具与主流语言运行时
- 资源限制：CPU、内存、磁盘、执行时长
- 文件持久化：同一 Session 内 Turn 间保持，容器临时存储保留 24 小时，Session 结束后销毁
- 环境变量：HOME=/data，LANG=en_US.UTF-8，SHELL=/bin/bash
- 网络策略：unrestricted/limited/allowed_hosts 三类
- 额外软件：通过 Environment.config.packages 在启动时安装

```mermaid
classDiagram
class Environment {
+string id
+string name
+object config
+string created_at
+string updated_at
}
class ContainerSpec {
+string os
+map packages
+object networking
+map resources
}
class Sandbox {
+string cwd
+string home
+map env_vars
+bool root_exec
}
Environment --> ContainerSpec : "包含"
ContainerSpec --> Sandbox : "驱动"
```

**图表来源**
- [容器参考:1-83](file://raw/cloud-agents/container-reference.md#L1-L83)
- [云端环境配置:1-98](file://raw/cloud-agents/environments.md#L1-L98)

**章节来源**
- [容器参考:1-83](file://raw/cloud-agents/container-reference.md#L1-L83)
- [云端环境配置:1-98](file://raw/cloud-agents/environments.md#L1-L98)

### Session 生命周期与状态机
- 状态：idle、processing、canceling、archived（终态）
- 关键规则：只有 idle 可接收消息；只有 processing 可取消；cancel 后回到 idle；长时间不活跃可能被系统自动归档
- SSE 事件：session.status_running、agent.thinking、agent.message、agent.tool_use、session.status_idle、terminated 等

```mermaid
stateDiagram-v2
[*] --> idle
idle --> processing : "收到 user.message"
processing --> canceling : "发起 cancel"
canceling --> idle : "cancel 完成"
processing --> idle : "status_idleend_turn/cancel/error 等"
idle --> archived : "terminated"
```

**图表来源**
- [Session 状态机:1-65](file://wiki/cloud-agents/concepts/session-lifecycle.md#L1-L65)
- [启动 Session:1-109](file://raw/cloud-agents/sessions.md#L1-L109)
- [Session 事件流:1-83](file://raw/cloud-agents/events-stream.md#L1-L83)

**章节来源**
- [Session 状态机:1-65](file://wiki/cloud-agents/concepts/session-lifecycle.md#L1-L65)
- [启动 Session:1-109](file://raw/cloud-agents/sessions.md#L1-L109)

### 事件流处理（SSE）
- 连接：GET /sessions/{session_id}/events/stream，Accept: text/event-stream
- 查询参数：after_id（断线重连）、delta_flush_interval_ms（message 刷新间隔）
- 心跳：约 15 秒一次 heartbeat，30 秒无事件主动断开重连
- 事件类型：user.message、session.status_running、span.model_request_start、agent.thinking、agent.message、agent.tool_use、agent.tool_result、agent.custom_tool_use、session.status_idle、span.model_request_end、session.error、terminated

```mermaid
sequenceDiagram
participant C as "客户端"
participant API as "Cloud Agents API"
participant S as "Session"
participant E as "事件流"
C->>API : "POST /sessions/{id}/eventsuser.message"
API->>S : "转发事件"
S-->>E : "session.status_running"
S-->>E : "span.model_request_start"
S-->>E : "agent.thinking可选"
S-->>E : "agent.message可分片 delta"
S-->>E : "agent.tool_use"
S-->>E : "agent.tool_result"
S-->>E : "session.status_idle"
S-->>E : "span.model_request_end"
S-->>E : "heartbeat约 15s"
S-->>E : "terminated终止"
```

**图表来源**
- [Session 事件流:1-83](file://raw/cloud-agents/events-stream.md#L1-L83)
- [SSE 事件流:1-63](file://wiki/cloud-agents/concepts/sse-event-stream.md#L1-L63)

**章节来源**
- [Session 事件流:1-83](file://raw/cloud-agents/events-stream.md#L1-L83)
- [SSE 事件流:1-63](file://wiki/cloud-agents/concepts/sse-event-stream.md#L1-L63)

### 权限策略与工具调用
- 权限策略：always_allow、always_ask、always_deny
- 运行时行为：allow 直接执行；ask 暂停等待 user.tool_confirmation；deny 返回被拒绝结果
- Pending Action 流程：agent.tool_use → session.status_idle（requires_action）→ user.tool_confirmation
- 自定义工具：不受 permission_policy 控制，需通过 user.custom_tool_result 回传结果

```mermaid
flowchart TD
ToolUse["agent.tool_use"] --> Check{"permission_policy.type"}
Check --> |always_allow| Exec["直接执行工具"]
Check --> |always_ask| Pause["发出 session.status_idlerequires_action"]
Pause --> Confirm["user.tool_confirmationallow/deny"]
Confirm --> |allow| Exec
Confirm --> |deny| DenyRes["返回被拒绝结果"]
Check --> |always_deny| DenyRes
```

**图表来源**
- [权限策略:1-90](file://raw/cloud-agents/permission-policies.md#L1-L90)
- [权限模型:1-81](file://wiki/cloud-agents/concepts/permission-model.md#L1-L81)

**章节来源**
- [权限策略:1-90](file://raw/cloud-agents/permission-policies.md#L1-L90)
- [权限模型:1-81](file://wiki/cloud-agents/concepts/permission-model.md#L1-L81)

### 技能系统（Skills）
- 技能以 .zip 包上传，包含 SKILL.md、templates、examples
- Agent 通过 skills 字段关联技能，每次上传同名技能创建新版本，Agent 始终使用最新版本
- 最佳实践：清晰描述触发条件、步骤精确、提供验证方法

```mermaid
sequenceDiagram
participant Dev as "开发者"
participant API as "Cloud Agents API"
participant Skill as "Skillzip"
participant Agent as "Agent"
Dev->>API : "POST /skills上传 zip"
API-->>Dev : "返回 skill_id"
Dev->>API : "PUT /agents/{id}skills : [{skill_id}]"
API-->>Dev : "返回 200，Agent 使用最新版本 Skill"
```

**图表来源**
- [技能:1-66](file://raw/cloud-agents/skills.md#L1-L66)

**章节来源**
- [技能:1-66](file://raw/cloud-agents/skills.md#L1-L66)

### 定义 Outcomes（结果评估）
- 通过 user.define_outcome 事件发送 Rubric（成功标准），指导 Agent 迭代工作
- 最佳实践：在发送任务指令前或同时发送 Outcome；使用编号列表便于逐项检查；长度控制在 500 字以内

**章节来源**
- [定义 Outcomes:1-40](file://raw/cloud-agents/outcomes.md#L1-L40)

### 持久化记忆（Memory Stores）
- Memory Store：按项目或领域划分的记忆仓库
- Entry：以 path 标识的一条记忆，写入/更新自动生成版本快照
- 在 Session 中通过 memory_store_ids 关联，Entry 挂载到容器内路径
- 支持多个 Memory Store，Entry path 可包含子目录

**章节来源**
- [持久化记忆:1-86](file://raw/cloud-agents/memory-stores.md#L1-L86)
- [容器沙箱:1-86](file://wiki/cloud-agents/concepts/container-sandbox.md#L1-L86)

### Vaults（密钥管理）
- Vault：凭证容器，Credential 绑定到 MCP 服务器 URL
- 安全性：access_token 永远不会在 API 响应中返回，加密存储，仅关联 Session 可在运行时访问
- 在 Session 中通过 vault_ids 关联，实现安全注入

**章节来源**
- [Vaults（密钥管理）:1-61](file://raw/cloud-agents/vaults.md#L1-L61)

### 文件上传与挂载
- 核心流程：上传文件 → 挂载到 Session → Agent 读取 → 下载产出文件
- purpose 字段：user_upload（不可下载）、tool_output/skill_output（可下载）、session_resource/agent_output
- 仅 tool_output 与 skill_output 可下载

**章节来源**
- [文件上传与挂载:1-60](file://raw/cloud-agents/files.md#L1-L60)

### Managed Agents（多线程编排）
- 核心概念：Coordinator（协调者线程）、Child thread（子线程）、Session Thread（sthr_ 前缀）
- 配置：在 Agent.multiagent 中设置 type: coordinator 与 agents 列表
- 控制工具：create_agent、Agent、send_to_agent、list_agents（Coordinator）；send_to_parent（Child）
- 限制：每个 Agent 最多 20 个子 Agent，每个 Session 最多 25 个并发线程

**章节来源**
- [Managed Agents:1-73](file://raw/cloud-agents/managed-agents.md#L1-L73)

## 依赖关系分析
- Agent 依赖 Environment（容器模板）与 Tools/Skills/Vaults/Memory Store
- Session 依赖 Agent 与 Environment，并通过 SSE 与客户端交互
- Event 流贯穿 Session 生命周期，驱动状态机转换
- Memory Store 与 Files 为 Session 提供上下文与产物存储
- Permissions 与 Outcomes 为 Session 提供安全与质量控制

```mermaid
graph LR
Agent --> Environment
Agent --> Tools
Agent --> Skills
Agent --> Vaults
Agent --> MemoryStore
Session --> Agent
Session --> Environment
Session --> SSE
Session --> Files
Permissions --> Session
Outcomes --> Session
```

**图表来源**
- [定义 Agent:1-121](file://raw/cloud-agents/define-agent.md#L1-L121)
- [云端环境配置:1-98](file://raw/cloud-agents/environments.md#L1-L98)
- [启动 Session:1-109](file://raw/cloud-agents/sessions.md#L1-L109)
- [Session 事件流:1-83](file://raw/cloud-agents/events-stream.md#L1-L83)
- [权限策略:1-90](file://raw/cloud-agents/permission-policies.md#L1-L90)
- [定义 Outcomes:1-40](file://raw/cloud-agents/outcomes.md#L1-L40)
- [持久化记忆:1-86](file://raw/cloud-agents/memory-stores.md#L1-L86)
- [文件上传与挂载:1-60](file://raw/cloud-agents/files.md#L1-L60)
- [Vaults（密钥管理）:1-61](file://raw/cloud-agents/vaults.md#L1-L61)

## 性能考量
- SSE vs 轮询：SSE 实时性强、复杂度高；轮询简单、延迟秒级，适合后端集成
- delta_flush_interval_ms：调节 agent.message 的增量刷新频率，平衡实时性与带宽
- 资源限制：CPU/内存/磁盘/执行时长，合理规划任务规模与并发
- 文件持久化：利用 Session 内 Turn 间保持与 Memory Store，减少重复 IO
- 网络策略：受限网络可降低外部依赖带来的不确定性

[本节为通用指导，不涉及具体文件分析]

## 故障排除指南
- 401 Unauthorized：检查 QODER_PAT 是否设置正确且未过期
- 400 Bad Request（Agent 创建）：检查请求体 JSON 格式、model 是否有效、tools 是否为数组
- Session 一直处于 idle：必须发送 user.message 事件才会触发执行
- SSE 流连接中断：重连时带 after_id=last_event_id，从断点继续
- GET /environments 返回空数组：新账号需先 POST /environments 创建默认环境
- 向 processing 状态发消息：返回 409 conflict_error，需先 cancel 或等待 idle
- 取消后继续使用：cancel 后回到 idle，可直接发新消息
- 容器磁盘文件保留：临时存储保留 24 小时，超时后磁盘可能回收，但 Session 仍可继续对话

**章节来源**
- [快速开始:113-129](file://raw/cloud-agents/quickstart.md#L113-L129)
- [启动 Session:96-109](file://raw/cloud-agents/sessions.md#L96-L109)
- [Session 事件流:60-83](file://raw/cloud-agents/events-stream.md#L60-L83)
- [云端环境配置:91-98](file://raw/cloud-agents/environments.md#L91-L98)

## 结论
Cloud Agents 通过“Agent + Environment + Session + Event Stream”的架构，提供了可复用、可版本化、可编排的云端 Agent 能力。其容器沙箱确保安全隔离，权限策略与 Outcomes 提供安全与质量控制，Memory Store、Vaults、Files 与 Skills 丰富了上下文与专业能力。配合 SSE 事件流，开发者可以在多种场景中高效集成与扩展。

[本节为总结性内容，不涉及具体文件分析]

## 附录

### 快速开始（步骤摘要）
- 获取 PAT 并设置环境变量
- 选择或创建 Environment
- 创建 Agent（含 model/system/tools/skills）
- 创建 Session（绑定 Agent 与 Environment）
- 发送 user.message 并通过 SSE 实时接收事件
- 使用 Outcomes 指导结果评估，必要时通过 Managed Agents 进行多线程编排

**章节来源**
- [快速开始:1-129](file://raw/cloud-agents/quickstart.md#L1-L129)

### 最佳实践清单
- Agent：命名规范、提示词精炼、最小工具集、善用 metadata、生产锁版本
- Environment：根据场景选择网络策略与预装依赖
- Session：合理使用 cancel、关注 usage 统计、断线重连使用 after_id
- Event：记录 last event id、处理 delta 拼接、监听 terminated
- Memory Store：多 Store 关联、路径规范、版本管理
- Skills：清晰描述触发条件与验证方法、版本管理
- Vaults：凭证加密存储、不可读取、及时吊销
- Files：区分 purpose、优先使用 tool_output/skill_output 下载

**章节来源**
- [定义 Agent:103-121](file://raw/cloud-agents/define-agent.md#L103-L121)
- [云端环境配置:82-98](file://raw/cloud-agents/environments.md#L82-L98)
- [启动 Session:85-95](file://raw/cloud-agents/sessions.md#L85-L95)
- [Session 事件流:76-83](file://raw/cloud-agents/events-stream.md#L76-L83)
- [持久化记忆:79-86](file://raw/cloud-agents/memory-stores.md#L79-L86)
- [技能:49-66](file://raw/cloud-agents/skills.md#L49-L66)
- [Vaults（密钥管理）:14-18](file://raw/cloud-agents/vaults.md#L14-L18)
- [文件上传与挂载:20-28](file://raw/cloud-agents/files.md#L20-L28)