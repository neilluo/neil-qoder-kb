# 维护API

<cite>
**本文引用的文件**
- [inbox.md](file://wiki/inbox.md)
- [log.md](file://wiki/log.md)
- [SCHEMA.md](file://SCHEMA.md)
- [index.md](file://wiki/index.md)
- [sync-docs.sh](file://scripts/sync-docs.sh)
- [ingest.sh](file://scripts/ingest.sh)
- [regression.py](file://scripts/regression.py)
- [regression-cases.yaml](file://tests/regression-cases.yaml)
- [regression-2026-06-28.md](file://tests/regression-2026-06-28.md)
- [regression-final.md](file://tests/regression-final.md)
- [regression-loop-latest.md](file://tests/regression-loop-latest.md)
- [session-lifecycle.md](file://wiki/cloud-agents/concepts/session-lifecycle.md)
- [permission-model.md](file://wiki/cloud-agents/concepts/permission-model.md)
- [troubleshooting.md](file://wiki/cloud-agents/guides/troubleshooting.md)
- [cli-permission-model.md](file://wiki/qodercli/concepts/cli-permission-model.md)
- [waker-permission.md](file://wiki/qoderwake/concepts/waker-permission.md)
- [kb-architecture.excalidraw](file://kb-architecture.excalidraw)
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
本文件系统化阐述“维护API”的完整操作体系，涵盖来源状态管理、日志记录与来源跟踪、维护者权限与操作流程、状态机管理、lint健康检查、矛盾检测与错误恢复协议，并提供维护者操作手册与故障排除指南。维护API以规则驱动的流水线为核心：通过官方文档同步脚本拉取最新资料，经由 ingest 流程编译为 wiki 结构化知识，再通过 lint 检查与回归测试保障质量，最终沉淀到日志与索引中，形成可追溯、可审计、可演进的知识资产。

## 项目结构
知识库采用“三层架构”与“多产品命名空间”组织方式：
- raw/{product}/：不可变的原始文档镜像（由官方文档同步脚本维护）
- wiki/{product}/：结构化知识（entities/concepts/guides/comparisons），遵循统一页面格式与证据等级标注
- SCHEMA.md：维护规则与质量标准，定义操作流程与验收准则

```mermaid
graph TB
subgraph "来源层"
RAW["raw/{product}/"]
end
subgraph "维护层"
SYNC["scripts/sync-docs.sh"]
INGEST["scripts/ingest.sh"]
LINT["lint 检查"]
REGRESSION["scripts/regression.py<br/>tests/regression-cases.yaml"]
end
subgraph "知识层"
WIKI["wiki/{product}/"]
INDEX["wiki/index.md"]
LOG["wiki/log.md"]
INBOX["wiki/inbox.md"]
end
RAW --> SYNC --> INGEST --> WIKI
WIKI --> INDEX
INGEST --> LOG
INGEST --> INBOX
WIKI --> LINT
WIKI --> REGRESSION
```

图表来源
- [SCHEMA.md](file://SCHEMA.md)
- [sync-docs.sh](file://scripts/sync-docs.sh)
- [ingest.sh](file://scripts/ingest.sh)
- [regression.py](file://scripts/regression.py)
- [regression-cases.yaml](file://tests/regression-cases.yaml)

章节来源
- [SCHEMA.md](file://SCHEMA.md)
- [index.md](file://wiki/index.md)

## 核心组件
- 来源状态机（Inbox）：统一登记 pending → processing → done 的来源状态，确保“写入优先”原则
- 操作日志（Log）：append-only 时间线，记录每次 ingest/lint/query-writeback 的触发原因、产出与影响
- 维护规则（SCHEMA）：定义三层架构、命名空间、页面格式、证据等级、操作流程与质量标准
- 索引（Index）：多产品分区索引，支撑检索与导航
- 同步与编译（sync-docs.sh、ingest.sh）：自动化拉取与增量编译
- 质量保障（lint、regression）：矛盾检测、过时内容识别、孤立页与断链检查、回归测试

章节来源
- [inbox.md](file://wiki/inbox.md)
- [log.md](file://wiki/log.md)
- [SCHEMA.md](file://SCHEMA.md)
- [index.md](file://wiki/index.md)

## 架构总览
维护API的控制流围绕“写入优先”展开：任何更新必须先在 inbox 与 log 中登记，随后执行编译与检查，最后更新索引与日志。架构图展示了各组件之间的依赖与交互。

```mermaid
sequenceDiagram
participant Source as "官方文档源"
participant Sync as "sync-docs.sh"
participant Ingest as "ingest.sh"
participant Inbox as "wiki/inbox.md"
participant Log as "wiki/log.md"
participant Wiki as "wiki/{product}/"
participant Index as "wiki/index.md"
participant Lint as "lint 检查"
participant Regress as "regression.py"
Source->>Sync : 提供最新文档
Sync->>Sync : 比对SHA/识别变更
Sync-->>Ingest : 触发增量编译
Ingest->>Inbox : 登记 pending
Ingest->>Log : 追加"进行中"条目
Ingest->>Wiki : 编译/更新页面
Ingest->>Index : 更新索引
Ingest->>Log : 追加完成条目
Wiki->>Lint : 健康检查矛盾/过时/孤立/缺页/断链
Wiki->>Regress : 回归测试阈值命中率
```

图表来源
- [sync-docs.sh](file://scripts/sync-docs.sh)
- [ingest.sh](file://scripts/ingest.sh)
- [inbox.md](file://wiki/inbox.md)
- [log.md](file://wiki/log.md)
- [SCHEMA.md](file://SCHEMA.md)
- [regression.py](file://scripts/regression.py)

## 详细组件分析

### 组件A：来源状态机（Inbox）
- 目标：统一登记与追踪所有来源变更，确保“写入优先”
- 状态机：pending → processing → done
- 规则要点：
  - 写入优先：登记 pending 与 log 中“进行中”后方可进入处理
  - 状态迁移：processing 用于正在蒸馏；done 用于已完成的来源
  - 来源格式：包含日期、类型、标题、raw 文件与 wiki 页面映射

```mermaid
flowchart TD
Start(["开始"]) --> Pending["登记 pending"]
Pending --> Processing["移至 processing正在蒸馏"]
Processing --> Done["移至 done已完成"]
Done --> End(["结束"])
```

图表来源
- [inbox.md](file://wiki/inbox.md)
- [SCHEMA.md](file://SCHEMA.md)

章节来源
- [inbox.md](file://wiki/inbox.md)
- [SCHEMA.md](file://SCHEMA.md)

### 组件B：操作日志（Log）
- 目标：append-only 时间线，记录每次维护操作的触发原因、产出与影响
- 格式：按日期分节，包含来源、创建/更新的页面、交叉引用、证据等级等
- 用途：审计、回溯、质量评估与汇报

章节来源
- [log.md](file://wiki/log.md)
- [SCHEMA.md](file://SCHEMA.md)

### 组件C：维护规则（SCHEMA）
- 目标：定义 wiki 结构、命名空间、页面格式、证据等级、操作流程与质量标准
- 关键规则：
  - 三层架构与命名空间：raw → wiki → 规则文件
  - 页面格式：标题、概述、详细内容、交叉引用、来源
  - 证据等级：official-docs、verified-by-api、user-reported
  - 操作流程：Ingest、Query、Query 回写、Lint
  - 质量标准：不重复 raw、可独立阅读、交叉引用丰富、面向回答、标注来源

章节来源
- [SCHEMA.md](file://SCHEMA.md)

### 组件D：索引（Index）
- 目标：多产品分区索引，支撑检索与导航
- 组织：按产品划分实体/概念/指南/对比四个类别
- 维护：每次 ingest 后必须更新

章节来源
- [index.md](file://wiki/index.md)
- [SCHEMA.md](file://SCHEMA.md)

### 组件E：同步与编译（sync-docs.sh、ingest.sh）
- sync-docs.sh：从官网拉取最新文档，比对 SHA，自动触发 ingest
- ingest.sh：调用 qodercli 按 SCHEMA 规则编译 raw → wiki，更新 index 与 log

```mermaid
sequenceDiagram
participant Cron as "定时任务"
participant Sync as "sync-docs.sh"
participant Git as "git/SHA 比对"
participant Ingest as "ingest.sh"
participant Qoder as "qodercli"
participant Wiki as "wiki/{product}/"
Cron->>Sync : 每晚触发
Sync->>Git : 比对远端与本地 SHA
Git-->>Sync : 有更新/无更新
Sync-->>Ingest : 有更新时触发
Ingest->>Qoder : 读取 raw 变更并编译
Qoder->>Wiki : 写入/更新页面
```

图表来源
- [sync-docs.sh](file://scripts/sync-docs.sh)
- [ingest.sh](file://scripts/ingest.sh)

章节来源
- [sync-docs.sh](file://scripts/sync-docs.sh)
- [ingest.sh](file://scripts/ingest.sh)
- [SCHEMA.md](file://SCHEMA.md)

### 组件F：质量保障（lint、regression）
- lint：定期或手动触发，检查矛盾、过时、孤立页、缺页、断链
- regression：基于关键字命中率的回归测试，阈值可配置，输出报告

```mermaid
flowchart TD
Start(["开始 Lint/Regression"]) --> LintCheck["lint 检查：矛盾/过时/孤立/缺页/断链"]
LintCheck --> LintOK{"通过？"}
LintOK --> |否| Fix["修复并重跑"]
LintOK --> |是| Regress["执行回归测试"]
Regress --> RegressOK{"命中率≥阈值？"}
RegressOK --> |否| Investigate["定位问题/补充用例"]
Investigate --> Regress
RegressOK --> |是| Report["生成报告并归档"]
Report --> End(["结束"])
```

图表来源
- [SCHEMA.md](file://SCHEMA.md)
- [regression.py](file://scripts/regression.py)
- [regression-cases.yaml](file://tests/regression-cases.yaml)

章节来源
- [SCHEMA.md](file://SCHEMA.md)
- [regression.py](file://scripts/regression.py)
- [regression-cases.yaml](file://tests/regression-cases.yaml)
- [regression-2026-06-28.md](file://tests/regression-2026-06-28.md)
- [regression-final.md](file://tests/regression-final.md)
- [regression-loop-latest.md](file://tests/regression-loop-latest.md)

### 组件G：状态机管理（Session 状态机示例）
- 目标：通过状态机约束 API 使用，避免非法状态转换导致的冲突
- 示例：Cloud Agents Session 状态机（idle → processing → canceling → archived）

```mermaid
stateDiagram-v2
[*] --> idle
idle --> processing : "user.message"
processing --> canceling : "cancel 请求"
canceling --> idle : "cancel 完成"
processing --> idle : "status_idle"
idle --> archived : "terminated"
canceling --> archived : "terminated"
archived --> [*]
```

图表来源
- [session-lifecycle.md](file://wiki/cloud-agents/concepts/session-lifecycle.md)

章节来源
- [session-lifecycle.md](file://wiki/cloud-agents/concepts/session-lifecycle.md)

### 组件H：权限与安全（多产品对比）
- Cloud Agents 权限模型：allow/ask/deny 的运行时行为与确认流程
- QoderCLI 权限模型：五种模式与决策顺序
- QoderWake 权限模型：工具防护、文件防护与内置工具策略

章节来源
- [permission-model.md](file://wiki/cloud-agents/concepts/permission-model.md)
- [cli-permission-model.md](file://wiki/qodercli/concepts/cli-permission-model.md)
- [waker-permission.md](file://wiki/qoderwake/concepts/waker-permission.md)

## 依赖关系分析
- 维护API依赖于 SCHEMA 规则文件作为权威契约
- sync-docs.sh 依赖官方文档源与 SHA 比对
- ingest.sh 依赖 qodercli 与 SCHEMA 规则
- lint 与 regression 依赖 wiki 内容与测试用例
- index 与 log 作为下游消费方，被所有操作流程更新

```mermaid
graph LR
SCHEMA["SCHEMA.md"] --> INGEST["ingest.sh"]
SCHEMA --> LINT["lint 检查"]
SCHEMA --> REGRESS["regression.py"]
SYNC["sync-docs.sh"] --> INGEST
INGEST --> WIKI["wiki/{product}/"]
INGEST --> LOG["wiki/log.md"]
INGEST --> INBOX["wiki/inbox.md"]
WIKI --> INDEX["wiki/index.md"]
WIKI --> LINT
WIKI --> REGRESS
```

图表来源
- [SCHEMA.md](file://SCHEMA.md)
- [sync-docs.sh](file://scripts/sync-docs.sh)
- [ingest.sh](file://scripts/ingest.sh)
- [regression.py](file://scripts/regression.py)

章节来源
- [SCHEMA.md](file://SCHEMA.md)
- [index.md](file://wiki/index.md)
- [log.md](file://wiki/log.md)
- [inbox.md](file://wiki/inbox.md)

## 性能考量
- 同步效率：通过 SHA 比对减少不必要的下载与编译
- 编译成本：按变更范围增量编译，避免全量重建
- 质量前置：lint 与 regression 在早期发现矛盾与回归风险，降低后期修复成本
- 可观测性：日志与索引提供可追溯性，便于定位性能瓶颈与异常

## 故障排除指南
- 认证与权限
  - 401/403：检查 PAT 设置与权限范围
  - 409 冲突：遵循状态机与版本控制规则，避免向错误状态发送操作
- 请求格式
  - 缺少必要字段或 JSON 格式错误：对照 SCHEMA 与示例页面
- 网络与事件流
  - SSE 中断：重连时带上 after_id 参数
- 过时与断链
  - lint 检测到过时或断链：根据证据等级与交叉引用规则补齐
- 回归测试失败
  - 用例未命中：检查关键字覆盖与页面内容一致性

章节来源
- [troubleshooting.md](file://wiki/cloud-agents/guides/troubleshooting.md)
- [SCHEMA.md](file://SCHEMA.md)
- [regression-2026-06-28.md](file://tests/regression-2026-06-28.md)
- [regression-final.md](file://tests/regression-final.md)
- [regression-loop-latest.md](file://tests/regression-loop-latest.md)

## 结论
维护API通过“写入优先”的来源状态机、严格的维护规则与自动化流水线，实现了从官方文档到结构化知识的高质量转化。结合 lint 与回归测试，确保知识库的准确性、一致性与可维护性。建议维护者严格遵循 SCHEMA 规范，充分利用日志与索引进行审计与溯源，并在出现异常时依据故障排除指南快速定位与修复。

## 附录

### 维护者操作手册（摘要）
- 同步：每晚 cron 触发 sync-docs.sh，自动比对并触发 ingest
- 编译：ingest.sh 按 SCHEMA 规则编译，先登记 inbox 与 log，再更新 wiki 与 index
- 质量：定期执行 lint，手动或自动触发 regression，确保命中率达标
- 审计：所有操作在 log 中 append-only 记录，配合 inbox 与 index 追踪来源与影响

章节来源
- [sync-docs.sh](file://scripts/sync-docs.sh)
- [ingest.sh](file://scripts/ingest.sh)
- [SCHEMA.md](file://SCHEMA.md)
- [log.md](file://wiki/log.md)
- [inbox.md](file://wiki/inbox.md)
- [index.md](file://wiki/index.md)