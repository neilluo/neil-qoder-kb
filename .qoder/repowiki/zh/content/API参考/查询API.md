# 查询API

<cite>
**本文引用的文件**
- [wiki/index.md](file://wiki/index.md)
- [SCHEMA.md](file://SCHEMA.md)
- [AGENTS.md](file://AGENTS.md)
- [SKILL.md](file://SKILL.md)
- [scripts/sync-docs.sh](file://scripts/sync-docs.sh)
- [scripts/ingest.sh](file://scripts/ingest.sh)
- [scripts/regression.py](file://scripts/regression.py)
- [tests/regression-cases.yaml](file://tests/regression-cases.yaml)
- [raw/cloud-agents/overview.md](file://raw/cloud-agents/overview.md)
- [wiki/cloud-agents/entities/agent.md](file://wiki/cloud-agents/entities/agent.md)
- [wiki/cloud-agents/concepts/session-lifecycle.md](file://wiki/cloud-agents/concepts/session-lifecycle.md)
- [wiki/cloud-agents/guides/quickstart.md](file://wiki/cloud-agents/guides/quickstart.md)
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
本文件面向“查询API”的使用与实现，聚焦于如何通过 wiki/index.md 定位页面并获取知识库内容。查询流程遵循“wiki/ → raw/ → 官网WebFetch”的三层回退策略：优先读取结构化的 wiki 编译知识，若信息不足则回退到原始 raw 文档，最终仍无法满足时才访问官网进行抓取。文档还覆盖查询参数、返回格式、错误处理与缓存策略，并提供查询示例与最佳实践。

## 项目结构
知识库采用三层架构：
- raw/：从官网同步的不可变原始文档镜像
- wiki/：由 LLM 编译维护的结构化知识（包含 index.md、log.md、各产品目录下的 entities/concepts/guides/comparisons）
- SCHEMA.md：维护规则与操作手册（定义 Ingest、Query、Lint 等流程）

```mermaid
graph TB
subgraph "知识库"
RAW["raw/ 原始文档"]
WIKI["wiki/ 结构化知识"]
SCHEMA["SCHEMA.md 维护规则"]
INDEX["wiki/index.md 全量索引"]
LOG["wiki/log.md 操作日志"]
end
subgraph "外部系统"
WEB["官网 docs.qoder.com"]
CLI["qodercli维护者工具"]
CRON["定时任务crontab"]
end
RAW --> CLI
WIKI --> INDEX
WIKI --> LOG
SCHEMA --> CLI
CRON --> RAW
RAW --> CLI
CLI --> WIKI
RAW -. "必要时回退抓取" .-> WEB
```

图表来源
- [SCHEMA.md:142-168](file://SCHEMA.md#L142-L168)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)

章节来源
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)
- [AGENTS.md:1-88](file://AGENTS.md#L1-L88)

## 核心组件
- wiki/index.md：多产品全量索引，用于快速定位目标页面
- wiki/*.md：结构化知识页，包含实体、概念、指南、对比等
- raw/*.md：官方文档镜像，作为回退来源
- SCHEMA.md：定义 Query 操作流程与回写规则
- scripts/sync-docs.sh：每日定时从官网拉取 raw 文档
- scripts/ingest.sh：调用 qodercli 将 raw 编译为 wiki
- scripts/regression.py 与 tests/regression-cases.yaml：回归测试，确保知识覆盖度

章节来源
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)
- [SCHEMA.md:159-189](file://SCHEMA.md#L159-L189)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

## 架构总览
查询API的执行路径如下：
1. 读取 wiki/index.md，根据关键词/主题定位候选页面
2. 读取 wiki/ 中的编译知识页，提取结构化信息
3. 若 wiki 信息不足，回退到 raw/ 对应文件补充细节
4. 若 raw 仍无足够信息，则通过 WebFetch 抓取官网文档
5. 回答完成后，依据 SCHEMA.md 的回写判定触发回写

```mermaid
sequenceDiagram
participant U as "用户/调用方"
participant Q as "查询API"
participant IDX as "wiki/index.md"
participant W as "wiki/*.md"
participant R as "raw/*.md"
participant G as "官网WebFetch"
U->>Q : "发起查询请求"
Q->>IDX : "读取索引，定位候选页面"
Q->>W : "读取结构化知识页"
alt "wiki信息不足"
Q->>R : "读取原始文档补充"
alt "raw仍不足"
Q->>G : "WebFetch 官网文档"
end
end
Q-->>U : "返回整合后的答案"
Q->>W : "回写判定满足条件时"
```

图表来源
- [SCHEMA.md:159-189](file://SCHEMA.md#L159-L189)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)

## 详细组件分析

### 查询流程与参数
- 触发条件：用户向 subagent 提问或调用查询接口
- 查询参数（抽象定义）：
  - 关键词/主题：用于在 wiki/index.md 中定位候选页面
  - 产品域：限定在 cloud-agents/qoderwake/qodercli/qoderdesktop/qoderwork 等命名空间
  - 分类过滤：entities/concepts/guides/comparisons
  - 回退开关：是否允许回退到 raw/ 或官网
- 返回格式（抽象定义）：
  - 结构化答案：包含摘要、来源标注、交叉引用链接
  - 证据等级：official-docs / verified-by-api / user-reported
  - 若无法回答：明确声明“未知”或“未找到相关信息”

```mermaid
flowchart TD
Start(["开始查询"]) --> ReadIndex["读取 wiki/index.md"]
ReadIndex --> FilterPages["按关键词/主题筛选候选页面"]
FilterPages --> LoadWiki["加载 wiki 结构化页面"]
LoadWiki --> Enough{"信息足够回答？"}
Enough --> |是| BuildAnswer["组装答案含来源/交叉引用"]
Enough --> |否| FallbackRaw["回退到 raw 原始文档"]
FallbackRaw --> RawEnough{"raw 足够？"}
RawEnough --> |是| BuildAnswer
RawEnough --> |否| WebFetch["WebFetch 官网文档"]
WebFetch --> BuildAnswer
BuildAnswer --> Writeback{"满足回写条件？"}
Writeback --> |是| Commit["回写到 wiki/ 并更新 index.md/log.md"]
Writeback --> |否| Done(["结束"])
```

图表来源
- [SCHEMA.md:159-189](file://SCHEMA.md#L159-L189)

章节来源
- [SCHEMA.md:159-189](file://SCHEMA.md#L159-L189)

### 索引与定位（wiki/index.md）
- 作用：提供多产品全量索引，按实体/概念/指南/对比分类组织
- 使用方式：查询时以关键词在 index 中检索，得到候选页面列表
- 维护要求：每次 Ingest 后必须更新 index.md

章节来源
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)
- [SCHEMA.md:207-228](file://SCHEMA.md#L207-L228)

### 编译知识（wiki/*.md）
- 页面格式：标题、概述、详细内容、交叉引用、来源
- 证据等级：official-docs / verified-by-api / user-reported + 日期
- 交叉引用：使用 [[page-name]] 格式，page-name 为文件名（不含 .md 和目录前缀）

章节来源
- [SCHEMA.md:104-141](file://SCHEMA.md#L104-L141)
- [SCHEMA.md:127-133](file://SCHEMA.md#L127-L133)

### 原始文档回退（raw/*.md）
- 来源：scripts/sync-docs.sh 每晚从官网同步到 raw/
- 作用：当 wiki 缺失细节或最新信息时，作为权威补充
- 注意：raw 为只读镜像，不直接修改

章节来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [raw/cloud-agents/overview.md:1-84](file://raw/cloud-agents/overview.md#L1-L84)

### 官网抓取（WebFetch）
- 触发条件：wiki 与 raw 均无法满足查询需求
- 目标：从 docs.qoder.com 拉取最新官方文档
- 策略：仅在必要时抓取，避免频繁访问

章节来源
- [SCHEMA.md:166-167](file://SCHEMA.md#L166-L167)

### 回写判定与质量标准
- 触发条件（满足任一即回写）：
  - 跨页综合：回答综合 3+ 个页面 → 创建 comparison 或 concept 页
  - 纠错补充：修正 wiki 错误或补充缺失 → 更新对应页面
  - 新话题：回答涉及 wiki 不存在的概念/实体/操作 → 创建新页面
  - 深度解析：产生超越 raw 表层的深入分析 → 创建 guide 页
- 不回写情况：纯 raw 直接转述、一问一答、内容已存在
- 质量标准：不重复 raw、可独立阅读、交叉引用丰富、面向回答、标注来源

章节来源
- [SCHEMA.md:170-195](file://SCHEMA.md#L170-L195)
- [SCHEMA.md:245-252](file://SCHEMA.md#L245-L252)

### 查询示例与最佳实践
- 示例1：查询 Agent 配置与 API
  - 步骤：在 wiki/index.md 中定位 agent 相关页面；读取 wiki/cloud-agents/entities/agent.md；若需细节回退到 raw/cloud-agents/define-agent.md；仍不足则 WebFetch 官网
  - 参考页面：[wiki/cloud-agents/entities/agent.md:1-81](file://wiki/cloud-agents/entities/agent.md#L1-L81)，[raw/cloud-agents/overview.md:1-84](file://raw/cloud-agents/overview.md#L1-L84)
- 示例2：查询 Session 生命周期
  - 步骤：在 wiki/index.md 中定位 session；读取 wiki/cloud-agents/concepts/session-lifecycle.md；必要时回退到 raw
  - 参考页面：[wiki/cloud-agents/concepts/session-lifecycle.md:1-65](file://wiki/cloud-agents/concepts/session-lifecycle.md#L1-L65)
- 示例3：快速开始与排障
  - 步骤：在 wiki/index.md 中定位 quickstart/troubleshooting；读取 wiki/cloud-agents/guides/quickstart.md
  - 参考页面：[wiki/cloud-agents/guides/quickstart.md:1-112](file://wiki/cloud-agents/guides/quickstart.md#L1-L112)

最佳实践：
- 优先使用 wiki/ 的结构化知识，减少歧义
- 回答必须标注来源（证据等级），并提供交叉引用
- 当回答涉及多个页面时，优先创建新的 concept/comparison/guide 页，而非简单拼接
- 严格遵循 SCHEMA.md 的页面格式与质量标准

章节来源
- [SKILL.md:18-26](file://SKILL.md#L18-L26)
- [wiki/cloud-agents/entities/agent.md:1-81](file://wiki/cloud-agents/entities/agent.md#L1-L81)
- [wiki/cloud-agents/concepts/session-lifecycle.md:1-65](file://wiki/cloud-agents/concepts/session-lifecycle.md#L1-L65)
- [wiki/cloud-agents/guides/quickstart.md:1-112](file://wiki/cloud-agents/guides/quickstart.md#L1-L112)

## 依赖关系分析
- 组件耦合：
  - 查询API依赖 wiki/index.md 的索引能力
  - wiki/*.md 依赖 SCHEMA.md 的格式与质量标准
  - raw/*.md 依赖 scripts/sync-docs.sh 的每日同步
  - 维护侧依赖 scripts/ingest.sh 与 qodercli
- 外部依赖：
  - 官网 docs.qoder.com 作为最终回退来源
  - crontab 定时任务驱动同步与编译

```mermaid
graph LR
QAPI["查询API"] --> IDX["wiki/index.md"]
QAPI --> WIKI["wiki/*.md"]
QAPI --> RAW["raw/*.md"]
QAPI --> WEB["官网WebFetch"]
RAW --> SYNC["scripts/sync-docs.sh"]
WIKI --> SCHEMA["SCHEMA.md"]
WIKI --> INGEST["scripts/ingest.sh"]
INGEST --> CLI["qodercli"]
```

图表来源
- [SCHEMA.md:142-168](file://SCHEMA.md#L142-L168)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)

章节来源
- [SCHEMA.md:142-168](file://SCHEMA.md#L142-L168)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)

## 性能考虑
- 索引命中优化：在 wiki/index.md 中按主题/实体/指南/对比分类组织，提高关键词检索效率
- 编译知识复用：wiki/*.md 已结构化，减少解析成本
- 回退策略节流：仅在 wiki 与 raw 均不足时才 WebFetch，降低对外部系统的压力
- 缓存策略（建议）：
  - 查询结果缓存：对相同关键词/主题的查询结果进行短期缓存，避免重复编译
  - 索引缓存：wiki/index.md 与 wiki/*.md 可缓存至内存，加速二次查询
  - 原始文档缓存：raw/*.md 作为只读镜像，可缓存至本地 SSD，缩短回退读取延迟
- 并发写入保护：维护侧采用单 agent 单 session 操作，避免 wiki/*.md 并发写入冲突

章节来源
- [AGENTS.md:82-88](file://AGENTS.md#L82-L88)

## 故障排除指南
- 现象：查询结果为空或“未知”
  - 排查：确认 wiki/index.md 是否存在相关索引；检查 wiki/*.md 是否存在；是否需要回退到 raw/ 或官网
  - 参考：[SCHEMA.md:164-168](file://SCHEMA.md#L164-L168)
- 现象：回答缺少来源或交叉引用
  - 排查：检查页面“来源”段落与“交叉引用”是否符合 SCHEMA.md 规范
  - 参考：[SCHEMA.md:104-141](file://SCHEMA.md#L104-L141)
- 现象：回写未触发
  - 排查：是否满足回写条件（跨页综合/纠错补充/新话题/深度解析）；是否标注来源
  - 参考：[SCHEMA.md:170-189](file://SCHEMA.md#L170-L189)
- 现象：raw 与 wiki 内容不一致
  - 排查：确认 scripts/sync-docs.sh 是否执行；是否触发 scripts/ingest.sh；检查 wiki/log.md
  - 参考：[scripts/sync-docs.sh:159-165](file://scripts/sync-docs.sh#L159-L165)，[scripts/ingest.sh:87-93](file://scripts/ingest.sh#L87-L93)
- 现象：知识覆盖率不足
  - 排查：使用 scripts/regression.py 与 tests/regression-cases.yaml 进行回归测试，评估关键词命中率
  - 参考：[scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)，[tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

章节来源
- [SCHEMA.md:104-141](file://SCHEMA.md#L104-L141)
- [SCHEMA.md:170-189](file://SCHEMA.md#L170-L189)
- [scripts/sync-docs.sh:159-165](file://scripts/sync-docs.sh#L159-L165)
- [scripts/ingest.sh:87-93](file://scripts/ingest.sh#L87-L93)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

## 结论
查询API以 wiki/index.md 为核心入口，结合 wiki/ 编译知识、raw/ 原始文档与官网 WebFetch，形成稳健的三层回退体系。通过严格的回写判定与质量标准，持续提升知识库的准确性与可维护性。建议在实际部署中配合缓存策略与并发写保护，确保查询性能与一致性。

## 附录
- 相关文件路径与职责
  - wiki/index.md：全量索引，定位候选页面
  - wiki/*.md：结构化知识页，格式与来源标注
  - raw/*.md：官方文档镜像，回退来源
  - SCHEMA.md：维护规则与操作手册
  - scripts/sync-docs.sh：官网同步脚本
  - scripts/ingest.sh：qodercli 编译脚本
  - scripts/regression.py 与 tests/regression-cases.yaml：回归测试

章节来源
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)
- [SCHEMA.md:142-168](file://SCHEMA.md#L142-L168)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)