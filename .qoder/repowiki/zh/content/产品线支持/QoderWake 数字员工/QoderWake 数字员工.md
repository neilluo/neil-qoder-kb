# QoderWake 数字员工

<cite>
**本文档引用的文件**
- [创建数字员工](file://raw/qoderwake/create-waker.md)
- [管理数字员工](file://raw/qoderwake/manage-wakers.md)
- [自动任务](file://raw/qoderwake/automated-tasks.md)
- [对话任务](file://raw/qoderwake/conversation-tasks.md)
- [场景示例](file://raw/qoderwake/examples.md)
- [任务类型](file://wiki/qoderwake/concepts/task-types.md)
- [权限模型](file://wiki/qoderwake/concepts/waker-permission.md)
- [自动触发机制](file://wiki/qoderwake/concepts/automated-trigger.md)
- [数字员工实体](file://wiki/qoderwake/entities/waker.md)
- [员工群组](file://wiki/qoderwake/entities/waker-group.md)
- [连接器](file://wiki/qoderwake/entities/connector.md)
- [配置指南](file://wiki/qoderwake/guides/waker-config-guide.md)
- [Cloud Agents vs QoderWake](file://wiki/qoderwake/comparisons/cloud-agents-vs-qoderwake.md)
</cite>

## 目录
1. [引言](#引言)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖关系分析](#依赖关系分析)
7. [性能考虑](#性能考虑)
8. [故障排除指南](#故障排除指南)
9. [结论](#结论)
10. [附录](#附录)

## 引言
本文件系统化梳理 QoderWake 数字员工体系，围绕自动化任务、对话任务、Waker 配置与管理展开，重点阐述触发机制、任务类型、权限控制与最佳实践，并提供与企业工作流程的集成方案与监控管理方法。读者可据此快速掌握从创建 Waker、配置技能与连接器、到设置权限与项目绑定，再到通过对话与自动任务驱动工作的完整闭环。

## 项目结构
本仓库以“原始文档”与“维基百科式知识库”双轨组织，前者提供官方使用手册，后者提供概念、实体与比较分析。QoderWake 相关内容主要分布在以下路径：
- raw/qoderwake：官方使用手册（创建、管理、任务、示例）
- wiki/qoderwake：概念、实体、指南与产品对比
- 其他模块（cloud-agents、qodercli、qoderdesktop、qoderwork）作为横向参考，便于理解产品矩阵与差异

```mermaid
graph TB
A["原始文档<br/>raw/qoderwake/*"] --> B["使用手册<br/>创建/管理/任务/示例"]
C["知识库<br/>wiki/qoderwake/*"] --> D["概念/实体/指南/对比"]
E["其他模块参考<br/>cloud-agents/qodercli/qoderdesktop/qoderwork"] --> F["横向对比与集成参考"]
B --> G["Waker 生命周期与配置"]
D --> G
F --> G
```

## 核心组件
- 数字员工（Waker）：本机部署的 AI 执行单元，绑定角色、具备记忆、技能、连接器与权限配置，支持三种任务驱动方式。
- 自动任务：通过定时、事件驱动或 API 触发，无人值守执行预设工作流。
- 对话任务：实时交互式派活，支持追问、审批、切换模型、查看产物与选择工作目录。
- 员工群组（Waker Group）：多 Waker 协作，Leader 拆解与协调，成员分工执行，适合复杂任务。
- 连接器：对外部工具/服务（如 GitHub、Jira、GitLab）进行认证与能力桥接。
- 权限模型：工具防护、文件防护与内置工具策略三重安全机制，高危操作触发审批卡片。

章节来源
- [数字员工实体:1-55](file://wiki/qoderwake/entities/waker.md#L1-L55)
- [任务类型:1-60](file://wiki/qoderwake/concepts/task-types.md#L1-L60)
- [自动触发机制:1-62](file://wiki/qoderwake/concepts/automated-trigger.md#L1-L62)
- [权限模型:1-49](file://wiki/qoderwake/concepts/waker-permission.md#L1-L49)
- [连接器:1-40](file://wiki/qoderwake/entities/connector.md#L1-L40)

## 架构总览
下图展示了 Waker 在系统中的角色定位与其与任务、连接器、权限的关系：

```mermaid
graph TB
subgraph "系统边界"
W["Waker数字员工"]
T1["对话任务"]
T2["自动任务"]
T3["群组任务"]
S["技能"]
C["连接器"]
P["权限模型"]
M["记忆"]
PRJ["项目"]
end
U["用户/外部系统"] --> |触发| T1
U --> |触发| T2
U --> |发起| T3
W --> |执行| T1
W --> |执行| T2
W --> |执行| T3
W --> S
W --> C
W --> P
W --> M
W --> PRJ
```

图表来源
- [数字员工实体:1-55](file://wiki/qoderwake/entities/waker.md#L1-L55)
- [任务类型:1-60](file://wiki/qoderwake/concepts/task-types.md#L1-L60)
- [自动触发机制:1-62](file://wiki/qoderwake/concepts/automated-trigger.md#L1-L62)
- [权限模型:1-49](file://wiki/qoderwake/concepts/waker-permission.md#L1-L49)
- [连接器:1-40](file://wiki/qoderwake/entities/connector.md#L1-L40)
- [管理数字员工:1-78](file://raw/qoderwake/manage-wakers.md#L1-L78)

## 详细组件分析

### 数字员工（Waker）创建与概览
- 创建入口：打开本地控制台，点击“创建 Waker”，选择角色模板或自定义角色，填写基本信息并保存。
- 首次引导：建议优先挂载技能、接入渠道，后续可逐步完善。
- 详情页导航：首页（状态/统计）、项目、触发任务、对话任务、记忆、技能、连接器、权限。

章节来源
- [创建数字员工:1-15](file://raw/qoderwake/create-waker.md#L1-L15)
- [数字员工实体:1-55](file://wiki/qoderwake/entities/waker.md#L1-L55)

### 自动任务：触发机制与 API 集成
- 触发方式（最多 5 种，可混用）：
  - 定时：一次性/周期性/复杂周期（如每日 9 点、每周一、每月 1 号）
  - 事件驱动：监听 GitHub 仓库的 Issue/PR/评论变化
  - API 触发：通过 HTTP 调用外部系统触发，适合 CI/Webhook/内部平台集成
- 管理操作：随时暂停/启用、立即运行测试、查看运行历史
- API 触发要点：
  - 使用 PAT（Personal Access Token）进行认证，请求头携带 Authorization: Bearer pt-xxx
  - 调用地址包含系统生成的 invoke_key，请求体可附加 prompt 与任务描述合并传递

```mermaid
sequenceDiagram
participant Ext as "外部系统"
participant API as "QoderWake API"
participant W as "Waker"
Ext->>API : "POST /v1/qoderwake/automation/invoke/{invoke_key}<br/>Authorization : Bearer pt-xxx<br/>Content-Type : application/json"
API->>API : "鉴权与参数校验"
API->>W : "触发自动任务执行"
W-->>API : "返回执行状态/产物"
API-->>Ext : "返回执行结果"
```

图表来源
- [自动任务:1-55](file://raw/qoderwake/automated-tasks.md#L1-L55)
- [自动触发机制:1-62](file://wiki/qoderwake/concepts/automated-trigger.md#L1-L62)

章节来源
- [自动任务:1-55](file://raw/qoderwake/automated-tasks.md#L1-L55)
- [自动触发机制:1-62](file://wiki/qoderwake/concepts/automated-trigger.md#L1-L62)

### 对话任务：交互式派活与产物可视化
- 交互能力：追问/打断/审批/切换模型/查看思考过程/查看产物/选择工作目录
- 适用场景：即时问题排查、方案讨论、小步快跑的迭代开发
- 审批机制：涉及文件改动、命令执行、联网等高风险动作时，Waker 会弹出审批卡片等待用户确认

章节来源
- [对话任务:1-18](file://raw/qoderwake/conversation-tasks.md#L1-L18)
- [权限模型:1-49](file://wiki/qoderwake/concepts/waker-permission.md#L1-L49)

### 员工群组（Waker Group）：多角色协作
- 组成：一位 Leader Waker 与若干成员 Waker
- 流程：用户在 Group Chat 发起任务 → Leader 理解意图 → 拆解/分工 → 成员执行 → 用户随时介入 → Leader 汇总交付
- 适用场景：跨角色方案产出、问题诊断到 PR 提交的全流程协作

章节来源
- [员工群组:1-51](file://wiki/qoderwake/entities/waker-group.md#L1-L51)

### 连接器：对外部系统的能力桥接
- 支持的服务：GitHub、Jira、GitLab 等
- 配置前提：事件触发依赖连接器监听外部平台变化
- 区分：连接器是“外部服务认证桥梁”，技能是“领域知识能力包”

章节来源
- [连接器:1-40](file://wiki/qoderwake/entities/connector.md#L1-L40)
- [配置指南:1-79](file://wiki/qoderwake/guides/waker-config-guide.md#L1-L79)

### 权限模型：工具防护、文件防护与内置工具策略
- 工具防护：命令注入、资源滥用、代码执行、网络滥用、敏感文件访问、权限提升等 6 类规则
- 文件防护：限定本地文件读写路径范围
- 内置工具策略：允许/询问/禁用
- 审批交互：触发高危规则时弹出审批卡片，确保人类监督

章节来源
- [权限模型:1-49](file://wiki/qoderwake/concepts/waker-permission.md#L1-L49)
- [管理数字员工:54-78](file://raw/qoderwake/manage-wakers.md#L54-L78)

### 配置指南：技能、连接器、项目、权限与记忆
- 技能：从市场安装、上传自定义、使用内置技能；建议先核心技能，再按需扩展
- 连接器：手动添加认证凭据；事件触发前提
- 项目：绑定本地目录或 Git 仓库，支持多源；项目有独立记忆
- 权限：初期使用“询问”策略，观察后再逐步开放“允许”
- 记忆：自动沉淀默认开启，定期检查与清理，手动写入关键约定

章节来源
- [配置指南:1-79](file://wiki/qoderwake/guides/waker-config-guide.md#L1-L79)
- [管理数字员工:20-78](file://raw/qoderwake/manage-wakers.md#L20-L78)

### 任务类型对比与选型建议
- 对话任务：最直接的派活方式，强调实时交互
- 自动任务：适合周期性或事件驱动场景，无人值守
- 群组任务：多 Waker 协作，Leader 拆解与协调
- 选型依据：是否需要 API 驱动、云端隔离、GUI 交互、本地持续运行、多角色协作等

章节来源
- [任务类型:1-60](file://wiki/qoderwake/concepts/task-types.md#L1-L60)
- [Cloud Agents vs QoderWake:1-65](file://wiki/qoderwake/comparisons/cloud-agents-vs-qoderwake.md#L1-L65)

### 场景示例：自动修复 Bug
- 方法 A（手动对话）：选择后端工程师角色的 Waker，在对话中输入需求并附上错误信息，确认后执行修复并提 PR；过程中涉及高风险动作会触发审批
- 方法 B（自动任务）：在“触发任务”中新建任务，触发方式选“事件”，监听 GitHub Issue 变化，描述为“新 Bug Issue 进来时自动分析并给出修复 PR”，保存后自动执行

章节来源
- [场景示例:1-20](file://raw/qoderwake/examples.md#L1-L20)
- [对话任务:1-18](file://raw/qoderwake/conversation-tasks.md#L1-L18)
- [自动任务:1-55](file://raw/qoderwake/automated-tasks.md#L1-L55)

## 依赖关系分析
- Waker 依赖技能与连接器以获得领域能力与外部系统访问能力
- 自动任务依赖连接器（事件驱动）与 PAT（API 触发）实现外部系统集成
- 权限模型贯穿所有任务执行路径，保障安全边界
- 项目为 Waker 提供工作空间与独立记忆，降低跨项目权限风险

```mermaid
graph LR
W["Waker"] --> SK["技能"]
W --> CT["连接器"]
W --> PM["权限模型"]
W --> PRJ["项目"]
AT["自动任务"] --> CT
AT --> PAT["PATAPI 触发"]
CG["群组任务"] --> W
DT["对话任务"] --> W
```

图表来源
- [数字员工实体:1-55](file://wiki/qoderwake/entities/waker.md#L1-L55)
- [自动触发机制:1-62](file://wiki/qoderwake/concepts/automated-trigger.md#L1-L62)
- [权限模型:1-49](file://wiki/qoderwake/concepts/waker-permission.md#L1-L49)
- [连接器:1-40](file://wiki/qoderwake/entities/connector.md#L1-L40)
- [配置指南:1-79](file://wiki/qoderwake/guides/waker-config-guide.md#L1-L79)

## 性能考虑
- 自动任务的触发频率与并发：合理设置最大次数与截止日期，避免无限循环与资源占用
- 事件驱动监听粒度：针对高频变更的仓库，建议采用更细粒度的过滤条件，减少无效执行
- 记忆与项目规模：项目体量较大时，建议拆分项目源，降低检索与同步成本
- 审批交互对吞吐的影响：初期采用“询问”策略有助于稳定，但可能增加人工干预频次，需平衡安全与效率

## 故障排除指南
- API 触发失败
  - 检查 PAT 是否正确、是否过期、是否在请求头中以 Bearer 方式携带
  - 确认 invoke_key 是否来自正确的自动任务详情页
- 事件驱动未触发
  - 确认已添加并配置相应连接器（如 GitHub）
  - 检查连接器凭据是否有效，监听规则是否匹配
- 高危操作被阻断
  - 查看审批卡片，确认是否允许该操作；必要时调整工具防护规则或文件防护范围
- 记忆异常
  - 进入记忆页进行搜索与清理，避免错误记忆影响后续任务

章节来源
- [自动任务:20-55](file://raw/qoderwake/automated-tasks.md#L20-L55)
- [权限模型:1-49](file://wiki/qoderwake/concepts/waker-permission.md#L1-L49)
- [管理数字员工:20-78](file://raw/qoderwake/manage-wakers.md#L20-L78)

## 结论
QoderWake 通过“对话任务 + 自动任务 + 群组任务”的多模态驱动，结合技能、连接器、项目与权限模型，构建了从即时交互到无人值守、从单人到多角色协作的完整工作流闭环。建议在实际落地中遵循“先核心技能、后扩展能力”的配置策略，以“询问”起步的权限策略，配合事件驱动与 API 集成，实现与企业现有 CI/CD、Issue 管理与本地开发流程的无缝衔接。

## 附录

### 企业集成方案与监控管理
- 集成方案
  - CI/CD 集成：通过 API 触发自动任务，将构建、测试、发布等流程纳入 Waker 工作流
  - Issue 管理：利用连接器监听 GitHub/Jira/GitLab 的 Issue/任务状态变化，自动触发诊断与修复任务
  - 本地开发：绑定项目工作区，实现代码补丁生成、静态检查与提交建议的自动化
- 监控管理
  - 关注触发任务数、对话任务数、工作热力图等指标，评估 Waker 的活跃度与负载
  - 定期审查权限策略与审批记录，确保合规与安全
  - 项目级记忆与技能组合的复盘，优化任务执行质量与稳定性

章节来源
- [配置指南:1-79](file://wiki/qoderwake/guides/waker-config-guide.md#L1-L79)
- [管理数字员工:7-18](file://raw/qoderwake/manage-wakers.md#L7-L18)
- [自动触发机制:1-62](file://wiki/qoderwake/concepts/automated-trigger.md#L1-L62)