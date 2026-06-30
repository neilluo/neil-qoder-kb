# Inbox状态机

<cite>
**本文引用的文件**
- [wiki/inbox.md](file://wiki/inbox.md)
- [SCHEMA.md](file://SCHEMA.md)
- [AGENTS.md](file://AGENTS.md)
- [scripts/sync-docs.sh](file://scripts/sync-docs.sh)
- [scripts/ingest.sh](file://scripts/ingest.sh)
- [wiki/log.md](file://wiki/log.md)
- [wiki/index.md](file://wiki/index.md)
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
8. [故障排查指南](#故障排查指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
本文件系统性阐述“来源状态机”（Inbox 状态机）的设计与使用方法，聚焦于三个核心状态：Pending（待处理）、Processing（处理中）、Done（已完成）。它定义了维护者在 wiki/inbox.md 中登记来源、更新状态、完成任务的标准流程，并结合仓库中的自动化脚本与规则文件，给出状态转换的触发条件、异常状态处理机制、最佳实践与常见问题解决方案。

## 项目结构
Inbox 状态机位于 wiki 层的顶层文件 wiki/inbox.md，配合 SCHEMA.md 的规则、AGENTS.md 的操作流程、以及 scripts/ 目录下的自动化脚本，共同构成完整的来源编译与状态管理闭环。

```mermaid
graph TB
subgraph "仓库根目录"
RAW["raw/"]
WIKI["wiki/"]
SCRIPTS["scripts/"]
SCHEMA["SCHEMA.md"]
AGENTS["AGENTS.md"]
KBARCH["kb-architecture.excalidraw"]
end
RAW --> |"官方文档镜像"| RAW
SCRIPTS --> |"sync-docs.sh<br/>检测变化并触发 ingest"| RAW
SCRIPTS --> |"ingest.sh<br/>调用 qodercli 执行编译"| WIKI
WIKI --> |"index.md<br/>多产品索引"| WIKI
WIKI --> |"log.md<br/>操作时间线"| WIKI
WIKI --> |"inbox.md<br/>来源状态机"| WIKI
AGENTS --> |"启动检查清单/错误恢复协议"| WIKI
SCHEMA --> |"页面格式/证据等级/写入优先"| WIKI
KBARCH --> |"架构图标注 inbox.md 为待处理任务"| WIKI
```

**图表来源**
- [SCHEMA.md:142-158](file://SCHEMA.md#L142-L158)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)
- [kb-architecture.excalidraw:749-804](file://kb-architecture.excalidraw#L749-L804)

**章节来源**
- [wiki/inbox.md:1-33](file://wiki/inbox.md#L1-L33)
- [SCHEMA.md:142-158](file://SCHEMA.md#L142-L158)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)
- [kb-architecture.excalidraw:749-804](file://kb-architecture.excalidraw#L749-L804)

## 核心组件
- 来源状态机（Inbox 状态机）
  - 三个核心状态：Pending（待处理）、Processing（处理中）、Done（已完成）
  - 状态机流转：pending → processing → done
  - 维护者在 wiki/inbox.md 中登记来源，遵循“写入优先”原则，先登记 pending，再进行编译与更新
- 规则与约束（SCHEMA.md）
  - 写入优先：在 wiki/inbox.md 登记来源（pending）+ 在 wiki/log.md 追加“⏳ 进行中”。只有这两步完成后才开始处理
  - 页面格式、证据等级标注、交叉引用规则等
- 自动化脚本
  - sync-docs.sh：检测 raw/ 变化，触发 ingest
  - ingest.sh：调用 qodercli 执行增量/全量/健康检查（lint）编译
- 维护者操作手册（AGENTS.md）
  - 启动检查清单：读取 wiki/index.md、wiki/log.md、wiki/inbox.md
  - Ingest 流程：写入优先、SHA256 对比、两阶段思考（CoT）、维护交叉引用、更新 index.md、更新 inbox done、log 完成
  - 错误恢复协议：检查 inbox/pending 与 log 中未关闭的 ⏳ 记录，判断中断点并恢复
- 日志与索引
  - wiki/log.md：记录每次操作的时间线
  - wiki/index.md：多产品全量索引，每次 ingest 后更新

**章节来源**
- [wiki/inbox.md:6-7](file://wiki/inbox.md#L6-L7)
- [SCHEMA.md:146-147](file://SCHEMA.md#L146-L147)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)
- [AGENTS.md:71-80](file://AGENTS.md#L71-L80)
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)

## 架构总览
Inbox 状态机与知识库编译流程的总体关系如下：

```mermaid
sequenceDiagram
participant User as "维护者"
participant Inbox as "wiki/inbox.md"
participant Log as "wiki/log.md"
participant Sync as "scripts/sync-docs.sh"
participant Ingest as "scripts/ingest.sh"
participant Qoder as "qodercli"
participant Wiki as "wiki/*"
participant Index as "wiki/index.md"
User->>Inbox : "登记来源pending"
User->>Log : "追加 ⏳ 进行中"
Note over Inbox,Log : "写入优先不可违反"
Sync->>Sync : "检测 raw/ 变化"
Sync-->>Ingest : "触发 ingest增量/全量"
Ingest->>Qoder : "执行编译读取变化的 raw 文件"
Qoder-->>Wiki : "更新 wiki 页面"
Qoder-->>Index : "更新 index.md"
User->>Inbox : "更新为 processing"
User->>Inbox : "完成后更新为 done"
User->>Log : "追加完成记录"
```

**图表来源**
- [SCHEMA.md:146-147](file://SCHEMA.md#L146-L147)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)

## 详细组件分析

### 状态机设计与三态转换
- 设计原则
  - 简洁明确：仅三个状态，避免复杂分支
  - 可追溯：通过 wiki/inbox.md 与 wiki/log.md 记录来源与进度
  - 可恢复：错误恢复协议确保中断后可定位并继续
- 三态定义
  - Pending（待处理）：新来源登记处，标记为“写入优先”
  - Processing（处理中）：正在蒸馏与编译的来源
  - Done（已完成）：编译完成并更新索引与日志
- 转换条件
  - pending → processing：维护者开始执行编译流程
  - processing → done：编译完成，更新 index.md 与 log.md，并将条目标记为 done

```mermaid
stateDiagram-v2
[*] --> 待处理
待处理 --> 处理中 : "开始编译"
处理中 --> 已完成 : "编译完成"
已完成 --> [*]
```

**图表来源**
- [wiki/inbox.md:6-7](file://wiki/inbox.md#L6-L7)
- [SCHEMA.md:146-147](file://SCHEMA.md#L146-L147)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)

**章节来源**
- [wiki/inbox.md:6-7](file://wiki/inbox.md#L6-L7)
- [SCHEMA.md:146-147](file://SCHEMA.md#L146-L147)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)

### 维护者操作流程（登记来源、更新状态、完成任务）
- 登记来源（写入优先）
  - 在 wiki/inbox.md 的“待处理”区域登记来源条目，格式为：[status] date | type | title | raw-file | wiki-pages
  - 同时在 wiki/log.md 追加“⏳ 进行中”记录
- 开始编译
  - 执行 ingest（由 sync-docs.sh 检测到变化后自动触发，或手动执行）
  - ingest.sh 调用 qodercli，读取变化的 raw 文件，按 SCHEMA.md 规则更新 wiki 页面
- 更新状态
  - 将 inbox 中对应的条目从 pending 更新为 processing
  - 编译完成后，将条目更新为 done，并在 log.md 追加完成记录
- 更新索引
  - 每次 ingest 后更新 wiki/index.md，确保索引与内容一致

```mermaid
flowchart TD
Start(["开始"]) --> Register["登记来源pending<br/>写入优先"]
Register --> LogAppend["追加 ⏳ 进行中 到 log.md"]
LogAppend --> Detect{"检测到变化？"}
Detect --> |是| Trigger["触发 ingestsync-docs.sh"]
Detect --> |否| Wait["等待变化"]
Trigger --> ExecIngest["执行 ingest.sh<br/>调用 qodercli"]
ExecIngest --> UpdateWiki["更新 wiki 页面"]
UpdateWiki --> UpdateIndex["更新 index.md"]
UpdateIndex --> MarkProcessing["更新为 processing"]
MarkProcessing --> MarkDone["更新为 done"]
MarkDone --> LogFinish["追加完成记录到 log.md"]
LogFinish --> End(["结束"])
Wait --> Detect
```

**图表来源**
- [SCHEMA.md:146-147](file://SCHEMA.md#L146-L147)
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)

**章节来源**
- [SCHEMA.md:146-147](file://SCHEMA.md#L146-L147)
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)

### 异常状态与处理机制
- 中断恢复
  - 当 ingest 中途失败时，维护者应：
    - 检查 wiki/inbox.md 中 pending/processing 状态条目
    - 检查 wiki/log.md 中未关闭的 ⏳ 记录
    - 判断中断点：只写了 inbox → 从 SHA256 检测继续；已蒸馏未更新 index → 从步骤 4 继续；无法确定 → 标记 [failed] 通知用户
    - 恢复后正常关闭
- 并发写入保护
  - 设计为单 agent 单 session 操作
  - 启动时检查 log.md 最近条目时间戳，如发现非本 session 的最近变更 → 暂停写入，报告用户
  - 不允许多 agent 同时写入同一 wiki 文件

```mermaid
flowchart TD
Start(["开始 Ingest"]) --> CheckInbox["检查 inbox.md 中 pending/processing"]
CheckInbox --> CheckLog["检查 log.md 中未关闭的 ⏳ 记录"]
CheckLog --> Decide{"中断点判断"}
Decide --> |仅写入 inbox| ResumeFromSHA["从 SHA256 检测继续"]
Decide --> |已蒸馏未更新 index| ResumeFromStep4["从步骤 4 继续"]
Decide --> |无法确定| MarkFailed["标记 [failed] 通知用户"]
ResumeFromSHA --> Finish(["完成"])
ResumeFromStep4 --> Finish
MarkFailed --> Finish
```

**图表来源**
- [AGENTS.md:71-80](file://AGENTS.md#L71-L80)

**章节来源**
- [AGENTS.md:71-80](file://AGENTS.md#L71-L80)

### 与架构图的对应关系
kb-architecture.excalidraw 中明确标注“inbox.md — 待处理任务”，体现了 Inbox 状态机在整体知识库架构中的位置与职责。

```mermaid
graph TB
Inbox["inbox.md<br/>待处理任务"] --> Arch["知识库架构图"]
Arch --> Raw["raw/*<br/>官方文档镜像"]
Arch --> Wiki["wiki/*<br/>结构化知识"]
```

**图表来源**
- [kb-architecture.excalidraw:749-804](file://kb-architecture.excalidraw#L749-L804)

**章节来源**
- [kb-architecture.excalidraw:749-804](file://kb-architecture.excalidraw#L749-L804)

## 依赖关系分析
- 规则依赖
  - SCHEMA.md 定义了页面格式、证据等级、写入优先等关键规则，是维护者执行 Ingest 的依据
- 脚本依赖
  - sync-docs.sh 依赖于官方文档站点的可用性与网络访问，用于检测 raw/ 变化并触发 ingest
  - ingest.sh 依赖 qodercli 的可用性与权限配置，负责实际的编译与更新
- 维护者依赖
  - AGENTS.md 提供启动检查清单与错误恢复协议，确保维护者按流程操作
- 数据依赖
  - wiki/inbox.md 与 wiki/log.md 是状态与进度的唯一权威来源
  - wiki/index.md 需要每次 ingest 后及时更新，保证索引一致性

```mermaid
graph LR
SCHEMA["SCHEMA.md"] --> AGENTS["AGENTS.md"]
AGENTS --> INBOX["wiki/inbox.md"]
AGENTS --> LOG["wiki/log.md"]
AGENTS --> INDEX["wiki/index.md"]
SYNC["scripts/sync-docs.sh"] --> INGEST["scripts/ingest.sh"]
INGEST --> QODER["qodercli"]
QODER --> WIKI["wiki/*"]
WIKI --> INDEX
```

**图表来源**
- [SCHEMA.md:142-158](file://SCHEMA.md#L142-L158)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)

**章节来源**
- [SCHEMA.md:142-158](file://SCHEMA.md#L142-L158)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)

## 性能考量
- 自动化检测与增量编译
  - sync-docs.sh 通过 SHA256 对比识别变化，避免不必要的全量编译
  - ingest.sh 支持增量模式，仅处理变化的文件，减少编译时间
- 并发写入保护
  - 单 session 操作与时间戳检查，降低冲突概率，提升稳定性
- 日志与索引更新
  - 每次 ingest 后立即更新 index.md，有助于后续查询与检索效率

[本节为一般性指导，不直接分析具体文件]

## 故障排查指南
- 无法触发 ingest
  - 检查 sync-docs.sh 是否成功下载远程文档并检测到变化
  - 确认网络可达性与官方文档站点状态
- ingest 中途失败
  - 按 AGENTS.md 的错误恢复协议执行：检查 inbox 与 log，定位中断点，选择从 SHA256 继续或从步骤 4 继续
  - 若无法确定中断点，标记 [failed] 并通知用户
- 并发写入冲突
  - 检查 log.md 最近条目时间戳，若发现非本 session 的变更，暂停写入并等待
- 状态未更新
  - 确认在完成编译后，已在 wiki/inbox.md 将条目更新为 done，并在 wiki/log.md 追加完成记录
  - 确认 wiki/index.md 已更新

**章节来源**
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [AGENTS.md:71-80](file://AGENTS.md#L71-L80)
- [AGENTS.md:82-88](file://AGENTS.md#L82-L88)

## 结论
Inbox 状态机以简洁、可追溯、可恢复为核心设计思想，通过“写入优先”的强制约束与严格的自动化脚本配合，确保来源编译流程的稳定与高效。维护者只需遵循 wiki/inbox.md、SCHEMA.md、AGENTS.md 的规范，并利用 sync-docs.sh 与 ingest.sh 的自动化能力，即可可靠地完成从来源登记到编译完成的全流程。

[本节为总结性内容，不直接分析具体文件]

## 附录
- 维护者操作清单
  - 启动时读取 wiki/index.md、wiki/log.md、wiki/inbox.md
  - 如有 pending，提醒用户是否执行 Ingest
  - 执行 Ingest：写入优先（inbox + log），SHA256 对比，两阶段思考（CoT），维护交叉引用，更新 index.md，更新 inbox done，log 完成
- 最佳实践
  - 始终遵循“写入优先”原则，先登记 pending 再开始编译
  - 保持 wiki/inbox.md 与 wiki/log.md 的实时更新，便于追踪与恢复
  - 每次 ingest 后立即更新 wiki/index.md，确保索引准确
  - 遇到中断时，按错误恢复协议定位并恢复，必要时标记 [failed]

**章节来源**
- [AGENTS.md:14-21](file://AGENTS.md#L14-L21)
- [AGENTS.md:26-33](file://AGENTS.md#L26-L33)
- [AGENTS.md:71-80](file://AGENTS.md#L71-L80)