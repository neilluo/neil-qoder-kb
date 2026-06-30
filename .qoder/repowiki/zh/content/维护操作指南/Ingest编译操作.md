# Ingest编译操作

<cite>
**本文引用的文件**
- [scripts/ingest.sh](file://scripts/ingest.sh)
- [scripts/sync-docs.sh](file://scripts/sync-docs.sh)
- [scripts/regression.py](file://scripts/regression.py)
- [SCHEMA.md](file://SCHEMA.md)
- [wiki/index.md](file://wiki/index.md)
- [wiki/log.md](file://wiki/log.md)
- [wiki/cloud-agents/entities/agent.md](file://wiki/cloud-agents/entities/agent.md)
- [wiki/cloud-agents/concepts/session-lifecycle.md](file://wiki/cloud-agents/concepts/session-lifecycle.md)
- [raw/cloud-agents/define-agent.md](file://raw/cloud-agents/define-agent.md)
- [raw/qodercli/quick-start.md](file://raw/qodercli/quick-start.md)
- [tests/regression-cases.yaml](file://tests/regression-cases.yaml)
- [tests/regression-2026-06-28.md](file://tests/regression-2026-06-28.md)
</cite>

## 目录
1. [简介](#简介)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖关系分析](#依赖关系分析)
7. [性能考虑](#性能考虑)
8. [故障排查指南](#故障排查指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
本指南面向Qoder知识库维护者，系统讲解Ingest编译操作的完整流程与最佳实践。重点围绕“2-Step CoT编译”：第一步“分析变化内容”，第二步“更新wiki页面”。同时深入说明SHA256对比机制、增量更新策略、交叉引用维护与index.md更新流程，并提供编译前准备、编译过程检查点、编译后验证、失败诊断、常见问题与性能优化建议，帮助维护者高效、准确地完成知识编译任务。

## 项目结构
知识库采用“raw → wiki”的双层结构：raw目录存放从官网同步来的原始文档镜像，wiki目录由LLM根据SCHEMA.md规则生成并维护的结构化知识。编译流程由脚本驱动，配合规则文件与测试用例保障质量。

```mermaid
graph TB
subgraph "原始数据(raw)"
R1["raw/cloud-agents/*.md"]
R2["raw/qodercli/*.md"]
R3["raw/qoderdesktop/*.md"]
R4["raw/qoderwake/*.md"]
R5["raw/qoderwork/*.md"]
end
subgraph "编译脚本"
S1["scripts/sync-docs.sh<br/>SHA256对比与增量拉取"]
S2["scripts/ingest.sh<br/>触发qodercli执行Ingest/Lint"]
S3["scripts/regression.py<br/>回归测试"]
end
subgraph "结构化知识(wiki)"
W1["wiki/index.md<br/>多产品全量索引"]
W2["wiki/log.md<br/>操作时间线"]
W3["wiki/cloud-agents/*<br/>entities/concepts/guides/comparisons"]
W4["wiki/qodercli/*"]
W5["wiki/qoderdesktop/*"]
W6["wiki/qoderwake/*"]
W7["wiki/qoderwork/*"]
end
R1 --> S1
R2 --> S1
R3 --> S1
R4 --> S1
R5 --> S1
S1 --> |"触发"| S2
S2 --> W1
S2 --> W2
S2 --> W3
S2 --> W4
S2 --> W5
S2 --> W6
S2 --> W7
S3 --> W1
S3 --> W3
```

图表来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [SCHEMA.md:33-102](file://SCHEMA.md#L33-L102)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)

章节来源
- [SCHEMA.md:33-102](file://SCHEMA.md#L33-L102)
- [scripts/sync-docs.sh:18-51](file://scripts/sync-docs.sh#L18-L51)
- [scripts/ingest.sh:21-22](file://scripts/ingest.sh#L21-L22)

## 核心组件
- Ingest脚本：负责解析参数、构建Prompt、调用qodercli执行编译或Lint，并在完成后输出状态。
- 同步脚本：从官网拉取文档，使用SHA256对比判断是否更新，若检测到更新则自动触发Ingest。
- 规则文件：定义wiki目录结构、页面格式、证据等级、交叉引用规则、Ingest/Lint操作流程等。
- 测试脚本：基于关键词命中率的回归测试，评估wiki覆盖度与质量。
- 索引与日志：index.md作为多产品全量索引，log.md记录每次操作的时间线与变更摘要。

章节来源
- [scripts/ingest.sh:24-81](file://scripts/ingest.sh#L24-L81)
- [scripts/sync-docs.sh:103-151](file://scripts/sync-docs.sh#L103-L151)
- [SCHEMA.md:142-206](file://SCHEMA.md#L142-L206)
- [scripts/regression.py:75-169](file://scripts/regression.py#L75-L169)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)

## 架构总览
Ingest编译遵循“写入优先”的原则：先登记来源与进度，再执行编译，最后更新索引与日志。整个流程由sync-docs.sh检测变化后自动触发，保证知识库与官网内容保持一致。

```mermaid
sequenceDiagram
participant Cron as "定时任务"
participant Sync as "sync-docs.sh"
participant Raw as "raw/"
participant Ingest as "ingest.sh"
participant Qcli as "qodercli"
participant Wiki as "wiki/"
Cron->>Sync : 每晚触发
Sync->>Raw : 拉取官网文档
Sync->>Sync : SHA256对比
alt 有更新
Sync->>Ingest : 调用脚本
Ingest->>Qcli : 构建Prompt并执行
Qcli->>Wiki : 写入/更新页面
Qcli->>Wiki : 更新index.md与log.md
else 无更新
Sync-->>Cron : 结束
end
```

图表来源
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)
- [SCHEMA.md:146-157](file://SCHEMA.md#L146-L157)

## 详细组件分析

### 2-Step CoT编译流程详解
- 第一步：分析变化内容
  - 识别变化来源：通过时间戳或SHA256对比确定raw/中发生变更的文件集合。
  - 理解变化语义：结合SCHEMA.md的页面格式与证据等级要求，理解变化对实体、概念、指南、对比页的影响。
  - 构建编译Prompt：根据变化文件集合生成面向qodercli的指令，强调“写入优先”与“严格遵循规则”。

- 第二步：更新wiki页面
  - 写入优先：在wiki/inbox.md登记来源（pending），并在wiki/log.md追加“⏳ 进行中”。
  - 更新受影响页面：实体页字段变化、概念页机制修正、指南页步骤调整。
  - 维护交叉引用：检查新增/删除的引用，确保每页至少3个出站引用。
  - 创建新页面：当新内容引入新概念/实体时，按分类创建新页。
  - 更新index.md：按产品与分类更新索引条目。
  - 完成记录：在log.md追加最终条目，标记完成。

```mermaid
flowchart TD
Start(["开始"]) --> Detect["检测变化文件"]
Detect --> HasChange{"是否存在变化？"}
HasChange --> |否| Skip["跳过编译"]
HasChange --> |是| BuildPrompt["构建编译Prompt"]
BuildPrompt --> WriteFirst["写入优先：登记来源/追加log"]
WriteFirst --> Compile["执行编译：更新/创建页面"]
Compile --> CrossRef["维护交叉引用"]
CrossRef --> CreateNew{"是否引入新概念/实体？"}
CreateNew --> |是| NewPage["创建新页面"]
CreateNew --> |否| UpdateIndex["更新index.md"]
NewPage --> UpdateIndex
UpdateIndex --> LogFinish["追加完成记录到log.md"]
LogFinish --> End(["结束"])
Skip --> End
```

图表来源
- [scripts/ingest.sh:60-81](file://scripts/ingest.sh#L60-L81)
- [SCHEMA.md:146-157](file://SCHEMA.md#L146-L157)

章节来源
- [scripts/ingest.sh:60-81](file://scripts/ingest.sh#L60-L81)
- [SCHEMA.md:142-157](file://SCHEMA.md#L142-L157)

### SHA256对比机制与增量更新策略
- 对比范围：对每个目标文件计算本地与远程内容的SHA256哈希。
- 判断逻辑：哈希不一致则认为内容有更新，进行替换并计数；一致则跳过。
- 自动触发：若检测到任何更新，同步脚本自动调用Ingest脚本执行增量编译。

```mermaid
flowchart TD
A["开始同步"] --> B["遍历目标文件"]
B --> C["下载远程内容至临时文件"]
C --> D{"本地文件存在？"}
D --> |否| E["直接写入本地文件"]
D --> |是| F["计算本地/远程SHA256"]
F --> G{"SHA256一致？"}
G --> |是| H["跳过"]
G --> |否| I["替换本地文件并计数"]
E --> J["继续下一个"]
H --> J
I --> J
J --> K["如有更新，触发Ingest"]
```

图表来源
- [scripts/sync-docs.sh:103-151](file://scripts/sync-docs.sh#L103-L151)

章节来源
- [scripts/sync-docs.sh:103-151](file://scripts/sync-docs.sh#L103-L151)

### 交叉引用维护与index.md更新流程
- 交叉引用规则：使用wikilink格式，page-name为文件名（不含.md与目录前缀），每页“交叉引用”段落列出所有出站链接。
- 维护策略：每次更新页面时检查是否新增引用；新增概念/实体时，确保被相关页面引用。
- index.md更新：按产品与分类（实体/概念/指南/对比）更新索引条目，确保与实际页面一致。

```mermaid
graph LR
A["实体页/概念页/指南页/对比页"] --> B["交叉引用段落"]
B --> C["校验引用完整性"]
C --> D{"是否新增引用？"}
D --> |是| E["补充/更新引用"]
D --> |否| F["保持不变"]
E --> G["更新index.md"]
F --> G
G --> H["提交/推送"]
```

图表来源
- [SCHEMA.md:134-141](file://SCHEMA.md#L134-L141)
- [SCHEMA.md:207-228](file://SCHEMA.md#L207-L228)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)

章节来源
- [SCHEMA.md:134-141](file://SCHEMA.md#L134-L141)
- [SCHEMA.md:207-228](file://SCHEMA.md#L207-L228)
- [wiki/index.md:1-132](file://wiki/index.md#L1-L132)

### 编译前准备、检查点与编译后验证
- 编译前准备
  - 确认qodercli可用且具备必要权限（脚本提供跳过权限选项，但建议按需配置）。
  - 确认SCHEMA.md与wiki目录结构符合预期。
  - 准备测试用例（regression-cases.yaml）以便编译后验证覆盖度。

- 编译过程检查点
  - 写入优先：确认inbox.md登记与log.md追加“⏳ 进行中”。
  - 变更范围：核对变化文件集合与Prompt是否一致。
  - 页面质量：检查页面格式、证据等级标注、交叉引用数量与完整性。

- 编译后验证
  - 回归测试：运行regression.py，评估关键词命中率是否达到阈值。
  - 索引一致性：核对index.md与实际页面的一致性。
  - 日志审计：核对log.md条目与实际操作一致。

章节来源
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)
- [SCHEMA.md:146-157](file://SCHEMA.md#L146-L157)
- [scripts/regression.py:75-169](file://scripts/regression.py#L75-L169)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)

### 示例：Agent实体页的编译与交叉引用
- 原始内容来源：raw/cloud-agents/define-agent.md
- 编译后页面：wiki/cloud-agents/entities/agent.md
- 关键交叉引用：与session、environment、skill、occ-versioning、managed-agents-threading等页面建立链接，确保读者可快速导航。

章节来源
- [raw/cloud-agents/define-agent.md:1-121](file://raw/cloud-agents/define-agent.md#L1-L121)
- [wiki/cloud-agents/entities/agent.md:1-81](file://wiki/cloud-agents/entities/agent.md#L1-L81)

### 示例：Session生命周期概念页的编译
- 原始内容来源：raw/cloud-agents/sessions.md、events-stream.md
- 编译后页面：wiki/cloud-agents/concepts/session-lifecycle.md
- 关键交叉引用：与session、event、sse-event-stream等页面建立链接，形成知识网络。

章节来源
- [wiki/cloud-agents/concepts/session-lifecycle.md:1-65](file://wiki/cloud-agents/concepts/session-lifecycle.md#L1-L65)

## 依赖关系分析
- sync-docs.sh依赖curl与shasum工具，用于远程拉取与哈希计算。
- ingest.sh依赖qodercli，通过Prompt驱动编译。
- regression.py依赖yaml或json（回退解析），用于关键词匹配与报告生成。
- SCHEMA.md为编译与测试的权威依据，决定wiki目录结构与页面格式。

```mermaid
graph TB
SD["scripts/sync-docs.sh"] --> CURL["curl/shasum"]
SD --> ING["scripts/ingest.sh"]
ING --> QCLI["qodercli"]
REG["scripts/regression.py"] --> YML["yaml/json 解析"]
ING --> SCH["SCHEMA.md"]
REG --> SCH
ING --> IDX["wiki/index.md"]
ING --> LOG["wiki/log.md"]
```

图表来源
- [scripts/sync-docs.sh:89-151](file://scripts/sync-docs.sh#L89-L151)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)
- [scripts/regression.py:21-59](file://scripts/regression.py#L21-L59)
- [SCHEMA.md:142-206](file://SCHEMA.md#L142-L206)

章节来源
- [scripts/sync-docs.sh:89-151](file://scripts/sync-docs.sh#L89-L151)
- [scripts/ingest.sh:87-89](file://scripts/ingest.sh#L87-L89)
- [scripts/regression.py:21-59](file://scripts/regression.py#L21-L59)
- [SCHEMA.md:142-206](file://SCHEMA.md#L142-L206)

## 性能考虑
- 增量优先：通过SHA256对比与时间戳筛选，仅处理变化文件，减少编译开销。
- Prompt优化：在Ingest脚本中明确列出变化文件与编译规则，降低LLM理解成本。
- 并行化：若后续扩展，可在同步阶段对不同产品并行拉取，编译阶段按产品并行执行（需注意wiki写入的原子性与索引更新顺序）。
- 缓存策略：对频繁访问的页面（如index.md）可考虑缓存，减少重复读取。

## 故障排查指南
- 同步失败
  - 现象：curl下载失败或无网络。
  - 排查：检查网络连通性、URL有效性；确认目标文档是否仍存在。
  - 处理：跳过失败项，保留现有文件，后续重试。

- 编译失败
  - 现象：qodercli执行异常或输出不符合规则。
  - 排查：检查Prompt是否完整、SCHEMA.md是否更新、wiki目录结构是否正确。
  - 处理：先执行--lint模式进行健康检查，修复问题后再执行编译。

- 交叉引用断裂
  - 现象：页面出现悬空wikilink。
  - 排查：使用Lint检查项逐条核对；确认index.md与实际页面一致。
  - 处理：补充缺失页面或修正引用链接。

- 回归测试未达标
  - 现象：关键词命中率低于阈值。
  - 排查：检查测试用例关键词是否合理；核对wiki内容覆盖度。
  - 处理：补充相关内容，重新运行测试。

章节来源
- [scripts/sync-docs.sh:89-151](file://scripts/sync-docs.sh#L89-L151)
- [scripts/ingest.sh:49-58](file://scripts/ingest.sh#L49-L58)
- [SCHEMA.md:196-206](file://SCHEMA.md#L196-L206)
- [scripts/regression.py:75-169](file://scripts/regression.py#L75-L169)

## 结论
通过“2-Step CoT编译”、SHA256对比与增量更新、严格的交叉引用维护与index.md更新流程，以及完善的编译前后检查与回归测试，Qoder知识库能够高效、稳定地保持与官网内容的一致性与高质量。维护者只需遵循本文提供的流程与最佳实践，即可可靠完成日常编译任务。

## 附录
- 常用命令
  - 全量编译：./scripts/ingest.sh --full
  - 增量编译：./scripts/ingest.sh
  - Lint检查：./scripts/ingest.sh --lint
  - 回归测试：python3 scripts/regression.py
- 关键文件路径
  - 编译脚本：scripts/ingest.sh
  - 同步脚本：scripts/sync-docs.sh
  - 回归脚本：scripts/regression.py
  - 规则文件：SCHEMA.md
  - 索引文件：wiki/index.md
  - 日志文件：wiki/log.md
  - 示例实体页：wiki/cloud-agents/entities/agent.md
  - 示例概念页：wiki/cloud-agents/concepts/session-lifecycle.md
  - 示例原始文档：raw/cloud-agents/define-agent.md
  - 示例CLI快速开始：raw/qodercli/quick-start.md
  - 测试用例：tests/regression-cases.yaml
  - 测试报告样例：tests/regression-2026-06-28.md