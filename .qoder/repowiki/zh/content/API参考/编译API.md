# 编译API

<cite>
**本文引用的文件**
- [scripts/ingest.sh](file://scripts/ingest.sh)
- [scripts/sync-docs.sh](file://scripts/sync-docs.sh)
- [scripts/regression.py](file://scripts/regression.py)
- [SCHEMA.md](file://SCHEMA.md)
- [SKILL.md](file://SKILL.md)
- [AGENTS.md](file://AGENTS.md)
- [wiki/index.md](file://wiki/index.md)
- [wiki/log.md](file://wiki/log.md)
- [wiki/inbox.md](file://wiki/inbox.md)
- [wiki/qodercli/concepts/cli-command-system.md](file://wiki/qodercli/concepts/cli-command-system.md)
- [wiki/qodercli/concepts/cli-hook-system.md](file://wiki/qodercli/concepts/cli-hook-system.md)
- [wiki/cloud-agents/entities/agent.md](file://wiki/cloud-agents/entities/agent.md)
- [tests/regression-cases.yaml](file://tests/regression-cases.yaml)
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
本文件系统性阐述“编译API”的工作机制与操作流程，围绕 scripts/ingest.sh 的使用方法，覆盖全量编译(--full)与增量编译模式，详细说明 qodercli 的编译过程：读取 raw/ 目录，调用 LLM 进行知识编译，更新 wiki/ 结构化知识。文档还包含编译规则、页面分类、交叉引用管理、质量检查、维护者操作指南与错误恢复策略，帮助读者高效地维护与扩展知识库。

## 项目结构
知识库采用三层架构：raw/（只读源文档镜像）、wiki/（LLM 编译的结构化知识）、SCHEMA.md（维护规则与质量标准）。编译API由以下脚本与文件协同完成：
- scripts/sync-docs.sh：从官网拉取最新文档至 raw/，并自动触发编译。
- scripts/ingest.sh：根据 SCHEMA.md 规则，将 raw/ 变化编译为 wiki/。
- SCHEMA.md：定义页面格式、证据等级、交叉引用规则、质量标准与操作流程。
- SKILL.md 与 AGENTS.md：分别作为技能定义与操作手册，指导维护者与 Agent 的行为。
- wiki/index.md、wiki/log.md、wiki/inbox.md：索引、日志与来源状态机，支撑编译与回写流程。
- tests/regression.py 与 tests/regression-cases.yaml：回归测试，保障编译质量。

```mermaid
graph TB
subgraph "源层"
RAW["raw/"]
end
subgraph "编译层"
SYNC["scripts/sync-docs.sh"]
INGEST["scripts/ingest.sh"]
SCHEMA["SCHEMA.md"]
end
subgraph "知识层"
WIKI["wiki/"]
INDEX["wiki/index.md"]
LOG["wiki/log.md"]
INBOX["wiki/inbox.md"]
end
subgraph "测试与技能"
REGRESS["scripts/regression.py"]
CASES["tests/regression-cases.yaml"]
SKILL["SKILL.md"]
AGENTS["AGENTS.md"]
end
RAW --> SYNC
SYNC --> INGEST
SCHEMA --> INGEST
INGEST --> WIKI
WIKI --> INDEX
WIKI --> LOG
WIKI --> INBOX
REGRESS --> WIKI
CASES --> REGRESS
SKILL --> INGEST
AGENTS --> INGEST
```

图表来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)
- [wiki/inbox.md:1-33](file://wiki/inbox.md#L1-L33)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)
- [SKILL.md:1-50](file://SKILL.md#L1-L50)
- [AGENTS.md:1-88](file://AGENTS.md#L1-L88)

章节来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)
- [wiki/inbox.md:1-33](file://wiki/inbox.md#L1-L33)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)
- [SKILL.md:1-50](file://SKILL.md#L1-L50)
- [AGENTS.md:1-88](file://AGENTS.md#L1-L88)

## 核心组件
- 编译入口：scripts/ingest.sh
  - 支持三种模式：--full（全量）、默认（增量）、--lint（健康检查）。
  - 通过 qodercli 以提示词驱动的方式执行编译，严格遵循 SCHEMA.md。
- 同步入口：scripts/sync-docs.sh
  - 从官网抓取文档，计算 SHA256 对比，仅更新变化文件，并在有更新时自动触发 ingest。
- 规则与质量：SCHEMA.md
  - 定义页面格式、证据等级、交叉引用规则、质量标准与操作流程。
- 维护者指南：SKILL.md、AGENTS.md
  - 明确三层架构、使用方式、页面分类与维护操作。
- 索引与日志：wiki/index.md、wiki/log.md、wiki/inbox.md
  - index.md 作为全量索引；log.md 记录每次操作；inbox.md 作为来源状态机。
- 质量保障：scripts/regression.py 与 tests/regression-cases.yaml
  - 基于关键词命中率的自动化回归测试，确保编译覆盖度。

章节来源
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)
- [SKILL.md:1-50](file://SKILL.md#L1-L50)
- [AGENTS.md:1-88](file://AGENTS.md#L1-L88)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)
- [wiki/inbox.md:1-33](file://wiki/inbox.md#L1-L33)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

## 架构总览
编译API遵循“写入优先”原则：先在 wiki/inbox.md 登记来源并在 wiki/log.md 追加“⏳ 进行中”，只有完成这两步后才开始处理。编译流程分为两阶段：
- 2-Step Chain-of-Thought（CoT）：先分析变化内容，再更新 wiki 页面。
- 交叉引用维护：在更新页面时检查并添加新的交叉引用，必要时创建新页面。
- 最终更新：index.md 与 log.md，确保索引与日志一致性。

```mermaid
sequenceDiagram
participant Cron as "Cron/触发器"
participant Sync as "sync-docs.sh"
participant Ingest as "ingest.sh"
participant LLM as "qodercli"
participant Wiki as "wiki/"
participant Index as "wiki/index.md"
participant Log as "wiki/log.md"
participant Inbox as "wiki/inbox.md"
Cron->>Sync : 每晚 22 : 00 检测 raw/ 变更
Sync->>Sync : 计算 SHA256 对比
Sync->>Ingest : 若有更新则触发 ingest
Ingest->>Inbox : 登记来源pending
Ingest->>Log : 追加“⏳ 进行中”
Ingest->>LLM : 传入提示词全量/增量/Lint
LLM->>Wiki : 编译并写入结构化知识
LLM-->>Index : 更新索引
LLM-->>Log : 追加完成记录
LLM-->>Inbox : 转移为 done
```

图表来源
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [scripts/ingest.sh:24-81](file://scripts/ingest.sh#L24-L81)
- [SCHEMA.md:142-158](file://SCHEMA.md#L142-L158)
- [wiki/inbox.md:1-33](file://wiki/inbox.md#L1-L33)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)

## 详细组件分析

### scripts/ingest.sh：编译入口与模式
- 全量编译（--full）
  - 读取 raw/ 下所有 markdown 文件，按 SCHEMA.md 规则创建实体页、概念页、指南页、对比页，并更新 index.md 与 log.md。
- 增量编译（默认）
  - 基于 wiki/log.md 的时间戳检测 raw/ 中的变更文件，仅对变化文件执行编译，更新受影响页面并维护交叉引用。
- Lint 检查（--lint）
  - 对 wiki/ 执行健康检查，逐项检查矛盾、过时、孤立页、缺页与断链问题，输出分级问题与修复建议。

```mermaid
flowchart TD
Start(["开始"]) --> ParseMode["解析参数<br/>--full / 默认 / --lint"]
ParseMode --> Full{"全量模式？"}
Full --> |是| ScanFull["扫描 raw/ 全量文件"]
Full --> |否| DetectChanges["检测 raw/ 变化文件"]
DetectChanges --> HasChanges{"有变化？"}
HasChanges --> |否| Skip["跳过编译"]
HasChanges --> |是| BuildPrompt["构建增量提示词"]
Full --> BuildPromptFull["构建全量提示词"]
BuildPrompt --> CallLLM["调用 qodercli 执行编译"]
BuildPromptFull --> CallLLM
CallLLM --> WriteIndex["更新 index.md"]
WriteIndex --> WriteLog["更新 log.md"]
WriteLog --> Done(["结束"])
Skip --> Done
```

图表来源
- [scripts/ingest.sh:24-81](file://scripts/ingest.sh#L24-L81)

章节来源
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)

### scripts/sync-docs.sh：自动同步与触发
- 产品维度：Cloud Agents 与 QoderWake，分别映射到 raw/cloud-agents/ 与 raw/qoderwake/。
- 同步策略：逐文件计算 SHA256，仅在内容变化时更新本地文件。
- 触发机制：若检测到更新，自动执行 ingest.sh，实现“官网 → raw/ → wiki/”的闭环。

```mermaid
sequenceDiagram
participant Cron as "Cron"
participant Sync as "sync-docs.sh"
participant CA as "Cloud Agents"
participant QW as "QoderWake"
participant RAW as "raw/"
participant INGEST as "ingest.sh"
Cron->>Sync : 每晚 22 : 00
Sync->>CA : 遍历文档映射并校验 SHA256
Sync->>QW : 遍历文档映射并校验 SHA256
Sync->>RAW : 写入变化文件
Sync->>INGEST : 若有更新则触发
```

图表来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)

章节来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)

### SCHEMA.md：编译规则与质量标准
- 三层架构与命名空间：raw/{product}/、wiki/{product}/、SCHEMA.md。
- 目录结构：entities/、concepts/、guides/、comparisons/，以及 index.md、log.md、inbox.md。
- 页面格式规范：标题、概述、详细内容、交叉引用、来源与证据等级。
- 交叉引用规则：使用 [[page-name]]，page-name 为文件名（不含 .md 和目录前缀）。
- 操作流程：Ingest（写入优先、2-Step CoT、维护交叉引用、更新 index.md 与 log.md）、Query（回写判定）、Lint（健康检查）。
- 质量标准：不重复 raw、可独立阅读、交叉引用丰富、面向回答、标注来源。

章节来源
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)

### SKILL.md 与 AGENTS.md：维护者与 Agent 指南
- SKILL.md：定义知识库的三层架构、使用方式、页面分类与维护操作（Sync、Ingest、Lint），并提供 API 快速参考。
- AGENTS.md：面向 AI coding agent 的操作手册，强调“写入优先”、2-Step CoT、健康检查维度与错误恢复协议。

章节来源
- [SKILL.md:1-50](file://SKILL.md#L1-L50)
- [AGENTS.md:1-88](file://AGENTS.md#L1-L88)

### wiki/index.md、wiki/log.md、wiki/inbox.md：索引与日志
- index.md：多产品全量索引，按实体、概念、指南、对比分类组织。
- log.md：操作时间线，记录每次 ingest、lint 与 query-writeback 的详细信息。
- inbox.md：来源状态机，记录 pending → processing → done 的状态流转。

章节来源
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)
- [wiki/inbox.md:1-33](file://wiki/inbox.md#L1-L33)

### scripts/regression.py 与 tests/regression-cases.yaml：质量保障
- regression.py：遍历 wiki/ 全部 .md 文件，基于 regression-cases.yaml 的关键词集合进行大小写不敏感的子串匹配，计算命中率并生成报告。
- regression-cases.yaml：定义阈值与用例矩阵，覆盖实体、概念、指南与对比等类别。

```mermaid
flowchart TD
LoadCases["加载 regression-cases.yaml"] --> LoadWiki["遍历 wiki/ 全部 .md"]
LoadWiki --> Corpus["拼接为语料 corpus"]
Corpus --> Match["对每个用例关键词进行匹配"]
Match --> Rate["计算命中率"]
Rate --> Threshold{"≥ 阈值？"}
Threshold --> |是| Pass["PASS"]
Threshold --> |否| Fail["FAIL"]
Pass --> Report["生成报告"]
Fail --> Report
```

图表来源
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

章节来源
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

### qodercli 编译过程示例：命令系统与钩子系统
- 命令系统（CLI Command System）：通过 / 前缀触发，分为 TUI 命令、Skill 命令与自定义命令，覆盖度与 Claude Code 对比清晰，实测验证并标注证据等级。
- 钩子系统（CLI Hook System）：生命周期 30 个事件点，5 种 Handler 类型，配置示例与输入输出 JSON 完整，支持 PreToolUse、PostToolUse 等典型场景。

章节来源
- [wiki/qodercli/concepts/cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [wiki/qodercli/concepts/cli-hook-system.md:1-210](file://wiki/qodercli/concepts/cli-hook-system.md#L1-L210)

## 依赖关系分析
- ingest.sh 依赖 SCHEMA.md 的规则与 wiki/ 的目录结构，调用 qodercli 执行编译。
- sync-docs.sh 依赖官网文档映射与 SHA256 对比，触发 ingest.sh。
- wiki/index.md、wiki/log.md、wiki/inbox.md 为编译与回写的基础设施。
- regression.py 依赖 tests/regression-cases.yaml 与 wiki/ 的内容，用于质量评估。

```mermaid
graph LR
SCHEMA["SCHEMA.md"] --> INGEST["scripts/ingest.sh"]
RAW["raw/"] --> SYNC["scripts/sync-docs.sh"]
SYNC --> INGEST
INGEST --> WIKI["wiki/"]
WIKI --> INDEX["wiki/index.md"]
WIKI --> LOG["wiki/log.md"]
WIKI --> INBOX["wiki/inbox.md"]
CASES["tests/regression-cases.yaml"] --> REGRESS["scripts/regression.py"]
REGRESS --> WIKI
```

图表来源
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)
- [wiki/inbox.md:1-33](file://wiki/inbox.md#L1-L33)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

章节来源
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)
- [wiki/inbox.md:1-33](file://wiki/inbox.md#L1-L33)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

## 性能考量
- 增量编译优先：通过时间戳或 SHA256 对比仅处理变化文件，减少 LLM 调用次数与编译开销。
- 2-Step CoT：先分析后编译，降低一次性复杂任务的失败概率。
- 交叉引用维护：在更新页面时同步检查与添加，避免后续检索成本上升。
- 回归测试：定期运行 regression.py，及时发现覆盖度下降并回溯修复。

## 故障排查指南
- Ingest 中断恢复
  - 检查 wiki/inbox.md 中 pending/processing 状态条目，定位中断点。
  - 检查 wiki/log.md 中未关闭的“⏳ 进行中”记录。
  - 根据中断阶段决定继续：仅写入 inbox → 从 SHA256 检测继续；已蒸馏未更新 index → 从步骤 4 继续；无法确定 → 标记 [failed] 并通知用户。
- 并发写入保护
  - 设计为单 agent 单 session 操作，启动时检查 log.md 最近条目时间戳，如发现非本 session 的最近变更 → 暂停写入，报告用户。
- Lint 健康检查
  - 按 SCHEMA.md 的六维检查项逐项修复：矛盾（P0）、过时（P1）、孤立（P2）、缺页（P1）、断链（P1）、空白（P2）。
- Query 回写判定
  - 满足任一触发条件即回写：跨页综合、纠错补充、新话题、深度解析；否则不回写。

章节来源
- [AGENTS.md:71-87](file://AGENTS.md#L71-L87)
- [SCHEMA.md:196-252](file://SCHEMA.md#L196-L252)

## 结论
编译API通过 scripts/ingest.sh 与 scripts/sync-docs.sh 实现“官网 → raw/ → wiki/”的自动化知识编译，严格遵循 SCHEMA.md 的规则与质量标准。配合 wiki/index.md、wiki/log.md、wiki/inbox.md 的基础设施与 regression.py 的回归测试，形成完整的维护闭环。qodercli 作为编译器，依据提示词驱动完成实体页、概念页、指南页与对比页的生成与更新，并通过交叉引用与证据等级提升知识的可检索性与可信度。

## 附录
- 维护者操作清单
  - 启动检查：读取 wiki/index.md、wiki/log.md 最近 5 条、wiki/inbox.md，如有 pending → 提醒执行 Ingest。
  - 编译操作：执行 scripts/ingest.sh（--full 或默认增量），等待完成并核对 index.md 与 log.md。
  - 健康检查：执行 scripts/ingest.sh --lint，按分级修复问题。
  - 回归测试：运行 scripts/regression.py，确保覆盖度达标。
- 错误恢复策略
  - Ingest 中断：根据 inbox 与 log 的状态定位中断点，按阶段继续或标记失败。
  - 并发冲突：暂停写入，等待当前 session 完成后再继续。
  - 数据不一致：通过 Lint 检查与回写判定修复，必要时回滚并重试。