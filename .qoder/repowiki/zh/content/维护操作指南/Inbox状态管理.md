# Inbox状态管理

<cite>
**本文引用的文件**
- [inbox.md](file://wiki/inbox.md)
- [log.md](file://wiki/log.md)
- [SCHEMA.md](file://SCHEMA.md)
- [AGENTS.md](file://AGENTS.md)
- [index.md](file://wiki/index.md)
- [ingest.sh](file://scripts/ingest.sh)
- [sync-docs.sh](file://scripts/sync-docs.sh)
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
本指南面向Qoder知识库维护者，系统讲解Inbox状态机的使用方法与最佳实践。Inbox作为“来源状态机”，用于登记、跟踪与推进从Raw Sources层到Wiki层的知识蒸馏任务。其状态机包含三个核心状态：Pending（待处理）、Processing（处理中）、Done（已完成）。维护者通过遵循“写入优先红线”与规范化的时间戳、证据等级标注、并发控制与错误恢复协议，可以高效、安全地完成任务调度与进度监控。

## 项目结构
Inbox状态管理涉及以下关键文件与脚本：
- wiki/inbox.md：Inbox状态机与任务登记入口
- wiki/log.md：操作日志，记录每次操作的起止与证据等级
- SCHEMA.md：维护规则与操作流程的权威依据
- AGENTS.md：维护者操作手册与并发控制、错误恢复协议
- wiki/index.md：多产品索引，用于Ingest后更新
- scripts/ingest.sh：调用qodercli执行增量/全量Ingest
- scripts/sync-docs.sh：检测raw/变化并触发Ingest
- kb-architecture.excalidraw：知识库架构图，展示Inbox在整体流程中的位置

```mermaid
graph TB
RAW["raw/ 原始文档镜像"]
SYNC["scripts/sync-docs.sh<br/>检测变化并触发Ingest"]
INGEST["scripts/ingest.sh<br/>调用qodercli执行蒸馏"]
INBOX["wiki/inbox.md<br/>来源状态机"]
LOG["wiki/log.md<br/>操作日志"]
INDEX["wiki/index.md<br/>多产品索引"]
WIKI["wiki/ 编译知识"]
RAW --> SYNC
SYNC --> INGEST
INGEST --> INBOX
INGEST --> LOG
INGEST --> INDEX
INGEST --> WIKI
```

图表来源
- [sync-docs.sh:129-164](file://scripts/sync-docs.sh#L129-L164)
- [ingest.sh:1-92](file://scripts/ingest.sh#L1-L92)
- [inbox.md:1-33](file://wiki/inbox.md#L1-L33)
- [log.md:1-96](file://wiki/log.md#L1-L96)
- [index.md:1-132](file://wiki/index.md#L1-L132)

章节来源
- [inbox.md:1-33](file://wiki/inbox.md#L1-L33)
- [log.md:1-96](file://wiki/log.md#L1-L96)
- [SCHEMA.md:142-157](file://SCHEMA.md#L142-L157)
- [AGENTS.md:22-33](file://AGENTS.md#L22-L33)
- [index.md:1-132](file://wiki/index.md#L1-L132)
- [ingest.sh:1-92](file://scripts/ingest.sh#L1-L92)
- [sync-docs.sh:129-164](file://scripts/sync-docs.sh#L129-L164)

## 核心组件
- Inbox状态机：定义Pending → Processing → Done的状态流转与格式规范
- 操作日志：记录每次Ingest的起止、证据等级与影响范围
- 维护规则：SCHEMA.md定义页面格式、证据等级、交叉引用与操作流程
- 维护者手册：AGENTS.md提供启动检查清单、并发控制与错误恢复协议
- 索引更新：Ingest完成后更新index.md，确保导航与搜索可用
- 自动化脚本：sync-docs.sh检测变化，ingest.sh执行蒸馏

章节来源
- [inbox.md:6-7](file://wiki/inbox.md#L6-L7)
- [SCHEMA.md:104-157](file://SCHEMA.md#L104-L157)
- [AGENTS.md:14-21](file://AGENTS.md#L14-L21)
- [index.md:1-132](file://wiki/index.md#L1-L132)
- [ingest.sh:24-81](file://scripts/ingest.sh#L24-L81)
- [sync-docs.sh:129-164](file://scripts/sync-docs.sh#L129-L164)

## 架构总览
Inbox状态机在知识库自动化流水线中的位置如下：
- sync-docs.sh检测raw/变化，若检测到更新则自动触发ingest.sh
- ingest.sh调用qodercli执行蒸馏，严格遵循SCHEMA.md的写入优先与流程
- 在wiki/inbox.md登记Pending，在wiki/log.md追加“⏳ 进行中”
- 蒸馏完成后将任务移至Processing，最终标记为Done，并更新index.md与log.md

```mermaid
sequenceDiagram
participant Dev as "维护者"
participant Sync as "sync-docs.sh"
participant Ingest as "ingest.sh"
participant Agent as "qodercli"
participant Inbox as "wiki/inbox.md"
participant Log as "wiki/log.md"
participant Index as "wiki/index.md"
Dev->>Sync : 触发文档同步
Sync->>Sync : 检测raw/变化
Sync->>Ingest : 有更新则触发
Ingest->>Agent : 执行蒸馏读取raw/，更新wiki/
Agent->>Inbox : 登记Pending写入优先红线
Agent->>Log : 追加"⏳ 进行中"
Agent->>Agent : 蒸馏与更新wiki页面
Agent->>Index : 更新索引
Agent->>Log : 追加完成条目
Agent->>Inbox : 标记Done从Processing移动
```

图表来源
- [sync-docs.sh:129-164](file://scripts/sync-docs.sh#L129-L164)
- [ingest.sh:24-81](file://scripts/ingest.sh#L24-L81)
- [SCHEMA.md:142-157](file://SCHEMA.md#L142-L157)
- [inbox.md:6-7](file://wiki/inbox.md#L6-L7)
- [log.md:1-96](file://wiki/log.md#L1-L96)
- [index.md:1-132](file://wiki/index.md#L1-L132)

## 详细组件分析

### Inbox状态机与格式规范
- 状态机：pending → processing → done
- 写入优先红线：收到任何更新的第一个动作必须在wiki/inbox.md登记pending
- 格式约定：每条任务记录包含状态、日期、类型、标题、原始文件、目标wiki页面
- 证据等级标注：在wiki页面的“来源”段落标注证据等级（official-docs、verified-by-api、user-reported）

```mermaid
flowchart TD
Start(["开始"]) --> Register["在wiki/inbox.md登记Pending"]
Register --> LogStart["在wiki/log.md追加'⏳ 进行中'"]
LogStart --> Distill["蒸馏raw/到wiki/按SCHEMA.md"]
Distill --> UpdateIndex["更新wiki/index.md"]
UpdateIndex --> LogDone["在wiki/log.md追加完成条目"]
LogDone --> MarkDone["在wiki/inbox.md标记Done从Processing移动"]
MarkDone --> End(["结束"])
```

图表来源
- [inbox.md:6-7](file://wiki/inbox.md#L6-L7)
- [SCHEMA.md:142-157](file://SCHEMA.md#L142-L157)
- [log.md:1-96](file://wiki/log.md#L1-L96)
- [index.md:1-132](file://wiki/index.md#L1-L132)

章节来源
- [inbox.md:6-7](file://wiki/inbox.md#L6-L7)
- [SCHEMA.md:127-133](file://SCHEMA.md#L127-L133)

### 登记待处理任务（Pending）
- 登记位置：在wiki/inbox.md的“Pending（待处理）”区域新增条目
- 格式要求：遵循“[status] date | type | title | raw-file | wiki-pages”的格式
- 证据等级：在wiki页面“来源”段落标注证据等级
- 时间戳管理：使用ISO日期格式，确保排序与审计一致性

章节来源
- [inbox.md:6-7](file://wiki/inbox.md#L6-L7)
- [SCHEMA.md:127-133](file://SCHEMA.md#L127-L133)

### 更新状态流程（Processing → Done）
- Processing阶段：蒸馏过程中的任务条目迁移到Processing区域
- Done阶段：蒸馏完成、索引更新、日志追加后，标记为Done
- 状态迁移：严格遵循pending → processing → done的顺序，不可逆

章节来源
- [inbox.md:13-15](file://wiki/inbox.md#L13-L15)
- [SCHEMA.md:142-157](file://SCHEMA.md#L142-L157)

### 监控处理进度
- 启动检查清单：每次新session启动时，读取wiki/index.md、wiki/log.md、wiki/inbox.md
- 日志追踪：通过wiki/log.md的条目与证据等级判断任务进展
- 索引核验：确认wiki/index.md已更新，确保导航与搜索可用

章节来源
- [AGENTS.md:14-21](file://AGENTS.md#L14-L21)
- [log.md:1-96](file://wiki/log.md#L1-L96)
- [index.md:1-132](file://wiki/index.md#L1-L132)

### 并发控制机制
- 设计原则：单agent单session操作
- 启动检查：读取wiki/log.md最近条目时间戳，若发现非本session的最近变更则暂停写入
- 写入保护：不允许多agent同时写入同一wiki文件

章节来源
- [AGENTS.md:82-87](file://AGENTS.md#L82-L87)

### 错误恢复与手动干预
- 恢复协议：当Ingest中途失败时，按以下步骤恢复
  1) 检查wiki/inbox.md中的pending/processing条目
  2) 检查wiki/log.md中未关闭的“⏳ 进行中”记录
  3) 判断中断点并决定从SHA256检测继续、从蒸馏步骤继续或标记[failed]
  4) 恢复后正常关闭
- 手动干预：若出现冲突或异常，先回滚到上一个稳定状态，再按协议重新执行

章节来源
- [AGENTS.md:71-80](file://AGENTS.md#L71-L80)

## 依赖关系分析
Inbox状态管理的关键依赖关系如下：
- wiki/inbox.md依赖SCHEMA.md的格式与证据等级标注规范
- wiki/log.md依赖SCHEMA.md的操作流程与日志格式
- scripts/ingest.sh依赖SCHEMA.md的Ingest流程与AGENTS.md的启动检查清单
- scripts/sync-docs.sh依赖ingest.sh的触发逻辑
- wiki/index.md依赖Ingest完成后的更新

```mermaid
graph LR
SCHEMA["SCHEMA.md<br/>维护规则"]
INBOX["wiki/inbox.md<br/>来源状态机"]
LOG["wiki/log.md<br/>操作日志"]
AGENTS["AGENTS.md<br/>维护者手册"]
INGEST["scripts/ingest.sh<br/>蒸馏执行"]
SYNC["scripts/sync-docs.sh<br/>变化检测"]
INDEX["wiki/index.md<br/>多产品索引"]
SCHEMA --> INBOX
SCHEMA --> LOG
SCHEMA --> INGEST
AGENTS --> INGEST
SYNC --> INGEST
INGEST --> INBOX
INGEST --> LOG
INGEST --> INDEX
```

图表来源
- [SCHEMA.md:142-157](file://SCHEMA.md#L142-L157)
- [inbox.md:6-7](file://wiki/inbox.md#L6-L7)
- [log.md:1-96](file://wiki/log.md#L1-L96)
- [AGENTS.md:22-33](file://AGENTS.md#L22-L33)
- [ingest.sh:24-81](file://scripts/ingest.sh#L24-L81)
- [sync-docs.sh:129-164](file://scripts/sync-docs.sh#L129-L164)
- [index.md:1-132](file://wiki/index.md#L1-L132)

章节来源
- [SCHEMA.md:142-157](file://SCHEMA.md#L142-L157)
- [AGENTS.md:22-33](file://AGENTS.md#L22-L33)
- [ingest.sh:24-81](file://scripts/ingest.sh#L24-L81)
- [sync-docs.sh:129-164](file://scripts/sync-docs.sh#L129-L164)

## 性能考量
- 增量优先：通过sync-docs.sh检测变化，避免全量扫描
- 写入优先：先登记pending并追加日志，再执行蒸馏，减少中间状态不一致
- 交叉引用：及时维护wikilink，降低查询时的回溯成本
- 并发控制：单agent单session写入，避免锁竞争与写入冲突

## 故障排查指南
- 未检测到变化：检查sync-docs.sh是否正确检测到raw/更新
- Ingest失败：根据AGENTS.md的错误恢复协议逐项排查
- 并发冲突：检查wiki/log.md最近条目时间戳，确认是否被其他session占用
- 证据等级缺失：在wiki页面“来源”段落补齐证据等级标注
- 索引未更新：确认Ingest流程是否完成index.md更新

章节来源
- [AGENTS.md:71-87](file://AGENTS.md#L71-L87)
- [log.md:1-96](file://wiki/log.md#L1-L96)
- [SCHEMA.md:127-133](file://SCHEMA.md#L127-L133)
- [index.md:1-132](file://wiki/index.md#L1-L132)

## 结论
通过严格遵循Inbox状态机与SCHEMA.md的规范，结合AGENTS.md的并发控制与错误恢复协议，维护者可以可靠地完成从Raw Sources到Wiki的知识蒸馏任务。建议在每次新session启动时执行启动检查清单，确保任务登记、日志记录与索引更新的完整性与一致性。

## 附录
- Inbox状态机位置参考：kb-architecture.excalidraw中标注“inbox.md — 待处理任务”
- 操作流程参考：SCHEMA.md的“操作：Ingest”与“操作：Query回写”

章节来源
- [kb-architecture.excalidraw:749-804](file://kb-architecture.excalidraw#L749-L804)
- [SCHEMA.md:142-188](file://SCHEMA.md#L142-L188)