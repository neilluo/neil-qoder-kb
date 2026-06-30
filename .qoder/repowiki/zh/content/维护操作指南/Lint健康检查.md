# Lint健康检查

<cite>
**本文引用的文件**
- [SCHEMA.md](file://SCHEMA.md)
- [AGENTS.md](file://AGENTS.md)
- [SKILL.md](file://SKILL.md)
- [scripts/ingest.sh](file://scripts/ingest.sh)
- [scripts/sync-docs.sh](file://scripts/sync-docs.sh)
- [scripts/regression.py](file://scripts/regression.py)
- [tests/regression-cases.yaml](file://tests/regression-cases.yaml)
- [tests/regression-2026-06-28.md](file://tests/regression-2026-06-28.md)
- [wiki/index.md](file://wiki/index.md)
- [wiki/log.md](file://wiki/log.md)
- [wiki/inbox.md](file://wiki/inbox.md)
- [wiki/cloud-agents/entities/agent.md](file://wiki/cloud-agents/entities/agent.md)
- [wiki/cloud-agents/concepts/occ-versioning.md](file://wiki/cloud-agents/concepts/occ-versioning.md)
</cite>

## 目录
1. [简介](#简介)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖分析](#依赖分析)
7. [性能考虑](#性能考虑)
8. [故障排查指南](#故障排查指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
本指南面向Qoder知识库维护者，提供一套完整的Lint健康检查操作手册。围绕6维健康检查体系（矛盾(P0)、过时(P1)、孤立(P2)、缺页(P1)、断链(P1)、空白(P2)），系统阐述检查标准、严重级别、识别方法、影响评估与修复建议，并配套自动化检查流程、人工复核程序、检查结果记录与跟踪机制。目标是帮助维护者高效执行健康检查，持续保持知识库质量标准。

## 项目结构
知识库采用Karpathy LLM Wiki三层架构：
- Raw层：从官网同步的不可变原始文档镜像（raw/）
- Wiki层：LLM编译维护的结构化知识（wiki/），遵循SCHEMA.md规则
- Schema层：维护规则与质量标准（SCHEMA.md）

```mermaid
graph TB
RAW["raw/ 原始文档镜像<br/>由 sync-docs.sh 同步"] --> INGEST["scripts/ingest.sh<br/>调用 qodercli 执行 Ingest"]
INGEST --> WIKI["wiki/ 结构化知识库"]
WIKI --> INDEX["wiki/index.md<br/>多产品索引"]
WIKI --> LOG["wiki/log.md<br/>操作日志"]
WIKI --> INBOX["wiki/inbox.md<br/>来源状态机"]
SCRIPT_SYNC["scripts/sync-docs.sh"] --> RAW
SCRIPT_LINT["scripts/ingest.sh --lint"] --> LINT_REPORT["Lint 报告输出"]
LINT_REPORT --> WIKI
```

图表来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SCHEMA.md:142-252](file://SCHEMA.md#L142-L252)

章节来源
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)

## 核心组件
- 维护规则与质量标准：SCHEMA.md定义了Wiki目录结构、页面格式、证据等级标注、交叉引用规则、Ingest/Query/Lint操作流程与质量标准。
- 维护操作手册：AGENTS.md明确了三大操作（Ingest/Query/Lint）的触发词、6维健康检查严重级别、文件操作权限、写入约定与错误恢复协议。
- 维护技能定义：SKILL.md提供了知识库的三层架构、使用方式、页面分类与维护操作（Sync/Ingest/Lint）。
- 自动化脚本：
  - scripts/sync-docs.sh：每日定时从官网拉取最新文档至raw/，检测SHA256变化后触发Ingest。
  - scripts/ingest.sh：封装Ingest与Lint两种模式，调用qodercli执行知识编译与健康检查。
- 测试与回归：scripts/regression.py与tests/regression-cases.yaml用于回归测试，辅助验证知识库内容覆盖度与质量。

章节来源
- [SCHEMA.md:142-252](file://SCHEMA.md#L142-L252)
- [AGENTS.md:43-88](file://AGENTS.md#L43-L88)
- [SKILL.md:36-50](file://SKILL.md#L36-L50)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

## 架构总览
下图展示健康检查在知识库维护流程中的位置与作用：

```mermaid
sequenceDiagram
participant Cron as "Cron 定时任务"
participant Sync as "sync-docs.sh"
participant Raw as "raw/"
participant Ingest as "ingest.sh"
participant Q as "qodercli"
participant Wiki as "wiki/"
participant Log as "wiki/log.md"
Cron->>Sync : 每晚 22 : 00 触发
Sync->>Raw : 拉取官网文档并对比SHA256
alt 有更新
Sync->>Ingest : 自动触发 Ingest
Ingest->>Q : 执行编译按 SCHEMA.md 规则
Q->>Wiki : 更新 wiki/ 页面
Q->>Log : 追加操作记录
else 无更新
Sync-->>Cron : 跳过
end
```

图表来源
- [scripts/sync-docs.sh:159-165](file://scripts/sync-docs.sh#L159-L165)
- [scripts/ingest.sh:87-93](file://scripts/ingest.sh#L87-L93)
- [SCHEMA.md:142-195](file://SCHEMA.md#L142-L195)

## 详细组件分析

### 6维健康检查体系与严重级别
- 矛盾（P0）：页面之间存在冲突说明，必须立即修复，避免误导用户。
- 过时（P1）：raw/已更新但wiki未同步，可能导致信息滞后。
- 孤立（P2）：没有任何入站wikilink的页面，影响知识网络完整性。
- 缺页（P1）：内容中提到但尚未创建的概念/页面，需补齐。
- 断链（P1）：所有[[wikilink]]都指向存在的页面，否则形成断链。
- 空白（P2）：页面内容空洞、缺乏实质性信息，需充实。

章节来源
- [AGENTS.md:43-46](file://AGENTS.md#L43-L46)
- [SCHEMA.md:196-206](file://SCHEMA.md#L196-L206)

### 矛盾（P0）检查
- 检查方法
  - 同类产品内跨页面对比：如Agent与Memory Store等实体页的字段说明是否一致。
  - 概念页一致性：如OCC版本控制在不同实体更新时的表述是否一致。
  - 交叉引用一致性：wikilink指向的页面内容与当前页引用是否一致。
- 影响评估
  - P0级问题直接影响用户对平台能力的理解与使用，必须优先处理。
- 修复建议
  - 明确权威来源（官方文档/实测），统一表述口径。
  - 更新冲突页面并补充交叉引用，必要时在log.md记录修订原因。
- 示例参考
  - Agent页与OCC版本控制页的引用一致性，确保更新流程一致。

章节来源
- [wiki/cloud-agents/entities/agent.md:68-81](file://wiki/cloud-agents/entities/agent.md#L68-L81)
- [wiki/cloud-agents/concepts/occ-versioning.md:46-56](file://wiki/cloud-agents/concepts/occ-versioning.md#L46-L56)

### 过时（P1）检查
- 检查方法
  - 通过sync-docs.sh的SHA256对比判断raw/文件是否更新。
  - 查看wiki/log.md中最近一次Ingest的时间与范围，确认是否覆盖最新raw。
- 影响评估
  - P1级问题导致知识库与官网信息不同步，可能引发用户困惑。
- 修复建议
  - 手动触发scripts/ingest.sh进行增量或全量编译，确保index.md与各页面更新。
  - 在log.md中记录触发条件与更新范围。

章节来源
- [scripts/sync-docs.sh:103-114](file://scripts/sync-docs.sh#L103-L114)
- [scripts/sync-docs.sh:141-151](file://scripts/sync-docs.sh#L141-L151)
- [SCHEMA.md:142-158](file://SCHEMA.md#L142-L158)

### 孤立（P2）检查
- 检查方法
  - 统计每个wiki页面的入站引用数量，若为0则标记为孤立页。
  - 通过wiki/index.md核对页面是否应被索引。
- 影响评估
  - P2级问题降低知识网络密度，影响检索与导航体验。
- 修复建议
  - 在相关页面添加入站引用，或将页面移动到合适分类以获得自然入站。
  - 若页面确实无用，考虑归档或删除并在log.md说明原因。

章节来源
- [SCHEMA.md:203](file://SCHEMA.md#L203)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)

### 缺页（P1）检查
- 检查方法
  - 在内容中搜索未创建的wikilink，确认是否遗漏页面。
  - 对照raw/与wiki/的差异，识别新增概念但未建页的情况。
- 影响评估
  - P1级问题导致用户点击无效，破坏知识连贯性。
- 修复建议
  - 按SCHEMA.md页面格式规范创建新页面，标注来源并添加交叉引用。
  - 更新wiki/index.md与log.md，确保索引与记录完整。

章节来源
- [SCHEMA.md:204](file://SCHEMA.md#L204)
- [SCHEMA.md:104-125](file://SCHEMA.md#L104-L125)

### 断链（P1）检查
- 检查方法
  - 遍历wiki/中所有wikilink，验证目标页面是否存在。
  - 对跨产品命名空间的引用进行特殊校验，确保文件名全局唯一且无冲突。
- 影响评估
  - P1级问题造成用户体验下降，需尽快修复。
- 修复建议
  - 修正或删除无效链接，补充缺失页面，确保命名空间与文件名规范一致。

章节来源
- [SCHEMA.md:205](file://SCHEMA.md#L205)
- [SCHEMA.md:31](file://SCHEMA.md#L31)

### 空白（P2）检查
- 检查方法
  - 评估页面内容长度与信息密度，识别空洞或重复内容。
  - 检查是否仅为raw内容的直接转述，缺乏提炼与组织。
- 影响评估
  - P2级问题降低知识库可用性，需逐步充实。
- 修复建议
  - 基于SCHEMA.md的页面格式规范重新组织内容，增加示例、表格与交叉引用。
  - 标注来源与证据等级，确保可追溯性。

章节来源
- [SCHEMA.md:245-252](file://SCHEMA.md#L245-L252)

### 自动化检查流程
- 触发条件
  - 定时任务：scripts/sync-docs.sh每晚22:00执行，检测到raw/更新后自动触发Ingest。
  - 手动触发：执行scripts/ingest.sh --lint进行健康检查。
- 流程步骤
  - 写入优先：在wiki/inbox.md登记来源（pending）并在wiki/log.md追加“⏳ 进行中”。
  - 读取变化的raw文件，理解语义后更新wiki中受影响的页面。
  - 维护wikilink交叉引用，必要时创建新页面。
  - 更新wiki/index.md并记录log。

```mermaid
flowchart TD
START(["开始 Lint"]) --> CHECK_RAW["检测 raw/ 变化"]
CHECK_RAW --> |有更新| INGEST_MODE["进入 Ingest 模式"]
CHECK_RAW --> |无更新| LINT_MODE["进入 Lint 模式"]
INGEST_MODE --> WRITE_INBOX["写入优先：登记 inbox + 追加 log"]
WRITE_INBOX --> UPDATE_WIKI["更新受影响页面"]
UPDATE_WIKI --> MAINTAIN_LINKS["维护交叉引用"]
MAINTAIN_LINKS --> UPDATE_INDEX["更新 index.md"]
UPDATE_INDEX --> DONE_INGEST["完成 Ingest 并记录日志"]
LINT_MODE --> RUN_LINT["执行 Lint 检查矛盾/过时/孤立/缺页/断链/空白"]
RUN_LINT --> REPORT["输出问题清单与修复建议"]
REPORT --> DONE_LINT["结束 Lint"]
```

图表来源
- [scripts/sync-docs.sh:159-165](file://scripts/sync-docs.sh#L159-L165)
- [scripts/ingest.sh:49-59](file://scripts/ingest.sh#L49-L59)
- [SCHEMA.md:142-158](file://SCHEMA.md#L142-L158)

章节来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SCHEMA.md:142-195](file://SCHEMA.md#L142-L195)

### 人工复核程序
- 复核要点
  - 交叉引用完整性：确保wikilink指向存在页面，避免断链。
  - 页面格式与来源标注：符合SCHEMA.md的页面格式规范与证据等级标注。
  - 内容一致性：同类产品内跨页面表述一致，避免矛盾。
- 复核流程
  - 维护者在完成自动化检查后，对高风险问题（P0/P1）进行人工复核与修正。
  - 在wiki/log.md中记录复核过程与修复结果，必要时补充证据等级。

章节来源
- [SCHEMA.md:104-125](file://SCHEMA.md#L104-L125)
- [SCHEMA.md:127-133](file://SCHEMA.md#L127-L133)

### 检查结果记录与跟踪
- 记录位置
  - wiki/log.md：每次操作后追加条目，包含触发条件、更新范围与证据等级。
  - wiki/inbox.md：来源状态机，记录pending/processing/done状态。
- 跟踪机制
  - 通过log.md的时间线与状态机，追踪问题发现、修复与验证过程。
  - 建议在修复后进行回归测试，确保覆盖度与命中率达标。

章节来源
- [SCHEMA.md:230-244](file://SCHEMA.md#L230-L244)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)
- [wiki/inbox.md:1-33](file://wiki/inbox.md#L1-L33)

### 检查工具使用方法
- scripts/ingest.sh
  - 全量Ingest：./scripts/ingest.sh --full
  - 增量Ingest：./scripts/ingest.sh
  - Lint检查：./scripts/ingest.sh --lint
- scripts/sync-docs.sh
  - 每晚22:00自动执行，检测raw/变化后触发Ingest。
- scripts/regression.py
  - 用法：python3 scripts/regression.py [--threshold 0.85] [--out tests/report.md]
  - 读取tests/regression-cases.yaml，遍历wiki/进行关键词匹配，输出报告。

章节来源
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

### 检查报告解读与问题分类处理
- 报告来源
  - scripts/ingest.sh --lint输出的问题清单与修复建议。
  - scripts/regression.py生成的回归测试报告，用于评估内容覆盖度。
- 问题分类
  - P0：立即修复，优先级最高。
  - P1：尽快修复，避免累积。
  - P2：纳入计划，逐步完善。
- 处理流程
  - 依据报告逐项核对，结合SCHEMA.md进行修复。
  - 在wiki/log.md中记录修复过程与证据等级，必要时补充来源。

章节来源
- [scripts/ingest.sh:49-59](file://scripts/ingest.sh#L49-L59)
- [scripts/regression.py:75-170](file://scripts/regression.py#L75-L170)
- [tests/regression-2026-06-28.md:1-125](file://tests/regression-2026-06-28.md#L1-L125)

## 依赖分析
- 组件耦合
  - scripts/sync-docs.sh与scripts/ingest.sh强耦合：前者负责数据源更新，后者负责知识编译与健康检查。
  - SCHEMA.md为wiki/维护的唯一权威规则，决定页面格式、命名与交叉引用。
- 外部依赖
  - 官网文档：作为raw/的权威来源，决定知识库内容的时效性与准确性。
  - qodercli：执行Ingest与Lint的核心工具，遵循SCHEMA.md规则。

```mermaid
graph TB
SYNC["scripts/sync-docs.sh"] --> RAW["raw/"]
SYNC --> INGEST["scripts/ingest.sh"]
INGEST --> Q["qodercli"]
Q --> WIKI["wiki/"]
WIKI --> SCHEMA["SCHEMA.md"]
WIKI --> LOG["wiki/log.md"]
WIKI --> INDEX["wiki/index.md"]
```

图表来源
- [scripts/sync-docs.sh:159-165](file://scripts/sync-docs.sh#L159-L165)
- [scripts/ingest.sh:87-93](file://scripts/ingest.sh#L87-L93)
- [SCHEMA.md:142-195](file://SCHEMA.md#L142-L195)

章节来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SCHEMA.md:142-252](file://SCHEMA.md#L142-L252)

## 性能考虑
- 自动化优先：通过定时任务与SHA256对比减少人工干预，提高效率。
- 增量更新：仅对变化的raw文件执行Ingest，降低计算与编译成本。
- 并发控制：单agent单session写入，避免并发写入冲突与数据损坏。

## 故障排查指南
- Ingest中途失败
  - 检查wiki/inbox.md中的pending/processing状态条目与wiki/log.md未关闭的“⏳”记录。
  - 判断中断点：仅写入inbox → 从SHA256检测继续；已蒸馏未更新index → 从步骤4继续；无法确定 → 标记[failed]并通知用户。
- Lint报告异常
  - 确认scripts/ingest.sh --lint参数正确，检查qodercli权限与配置。
  - 对断链与缺页问题，逐一核对wikilink与目标页面存在性。
- 回归测试不达标
  - 调整scripts/regression.py阈值参数，优化wiki内容覆盖度与关键词匹配。

章节来源
- [AGENTS.md:71-87](file://AGENTS.md#L71-L87)
- [scripts/ingest.sh:49-59](file://scripts/ingest.sh#L49-L59)
- [scripts/regression.py:172-192](file://scripts/regression.py#L172-L192)

## 结论
通过6维健康检查体系与自动化脚本配合，Qoder知识库能够持续保持高质量与高一致性。维护者应遵循SCHEMA.md与AGENTS.md的规则，严格执行写入优先、交叉引用与证据等级标注，结合Lint与回归测试，确保知识库内容准确、完整、可追溯。

## 附录
- 快速参考
  - 启动检查清单：读取wiki/index.md、wiki/log.md最近5条、wiki/inbox.md，如有pending提醒执行Ingest。
  - 维护操作：Sync（scripts/sync-docs.sh）、Ingest（scripts/ingest.sh）、Lint（scripts/ingest.sh --lint）。
  - 质量标准：不重复raw、可独立阅读、交叉引用丰富、面向回答、标注来源。

章节来源
- [AGENTS.md:14-21](file://AGENTS.md#L14-L21)
- [SKILL.md:36-50](file://SKILL.md#L36-L50)
- [SCHEMA.md:245-252](file://SCHEMA.md#L245-L252)