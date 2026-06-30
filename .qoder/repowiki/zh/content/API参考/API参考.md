# API参考

<cite>
**本文引用的文件**
- [SCHEMA.md](file://SCHEMA.md)
- [SKILL.md](file://SKILL.md)
- [AGENTS.md](file://AGENTS.md)
- [scripts/sync-docs.sh](file://scripts/sync-docs.sh)
- [scripts/ingest.sh](file://scripts/ingest.sh)
- [wiki/cloud-agents/entities/agent.md](file://wiki/cloud-agents/entities/agent.md)
- [wiki/cloud-agents/entities/session.md](file://wiki/cloud-agents/entities/session.md)
- [wiki/cloud-agents/concepts/session-lifecycle.md](file://wiki/cloud-agents/concepts/session-lifecycle.md)
- [wiki/cloud-agents/concepts/occ-versioning.md](file://wiki/cloud-agents/concepts/occ-versioning.md)
- [wiki/cloud-agents/guides/quickstart.md](file://wiki/cloud-agents/guides/quickstart.md)
- [wiki/cloud-agents/comparisons/tools-vs-skills.md](file://wiki/cloud-agents/comparisons/tools-vs-skills.md)
- [raw/cloud-agents/overview.md](file://raw/cloud-agents/overview.md)
- [tests/regression-cases.yaml](file://tests/regression-cases.yaml)
</cite>

## 目录
1. [简介](#简介)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖分析](#依赖分析)
7. [性能考虑](#性能考虑)
8. [故障排除指南](#故障排除指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
本文件为 Qoder 知识库的完整 API 参考，聚焦 Cloud Agents 产品线的查询与维护能力，覆盖 Sync API、Ingest API、Query API 与 Lint API 的规范说明。内容基于三层架构（raw 原始镜像 → wiki LLM 编译知识 → SCHEMA 维护规则）整理，确保开发者能够准确理解 API 的 HTTP 方法、URL 模式、请求/响应模式、认证方式、错误处理策略与性能优化建议，并据此进行稳定集成。

## 项目结构
- raw/{product}/：不可变的原始文档镜像，由 Sync 脚本从官网抓取并维护。
- wiki/{product}/：LLM 编译后的结构化知识，包含实体、概念、指南与对比页面。
- SCHEMA.md：Wiki 维护规则与质量标准，定义 ingest、query、lint 的流程与格式要求。
- scripts/sync-docs.sh：自动同步脚本，负责从官网拉取最新文档到 raw/。
- scripts/ingest.sh：调用 qodercli 执行 ingest/lint，按 SCHEMA 规则更新 wiki/。
- SKILL.md：知识库技能定义与基础 API 信息（Base URL、认证、分页、并发控制）。
- AGENTS.md：AI Agent 操作手册，明确三大操作与写入约定。

```mermaid
graph TB
subgraph "知识库三层架构"
RAW["raw/ 原始文档镜像"]
WIKI["wiki/ LLM编译知识"]
SCHEMA["SCHEMA.md 维护规则"]
end
SYNC["scripts/sync-docs.sh 同步脚本"]
INGEST["scripts/ingest.sh 维护脚本"]
SKILL["SKILL.md 基础API信息"]
AGENTS["AGENTS.md Agent操作手册"]
SYNC --> RAW
INGEST --> WIKI
SCHEMA --> INGEST
SKILL --> INGEST
AGENTS --> INGEST
```

图表来源
- [SCHEMA.md:142-195](file://SCHEMA.md#L142-L195)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SKILL.md:44-49](file://SKILL.md#L44-L49)
- [AGENTS.md:22-46](file://AGENTS.md#L22-L46)

章节来源
- [SCHEMA.md:142-195](file://SCHEMA.md#L142-L195)
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SKILL.md:44-49](file://SKILL.md#L44-L49)
- [AGENTS.md:22-46](file://AGENTS.md#L22-L46)

## 核心组件
- Sync API：从官网抓取最新文档到 raw/，支持 Cloud Agents 与 QoderWake 两类产品。
- Ingest API：调用 qodercli 读取 raw/ 变化，按 SCHEMA 规则更新 wiki/，支持全量、增量与 Lint。
- Query API：面向用户提问的检索流程，优先读取 wiki/index.md 与 wiki/ 编译知识，不足时回退 raw/，仍不足则 WebFetch 官网。
- Lint API：健康检查，检测矛盾、过时、孤立页、缺页与断链等问题。

章节来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SCHEMA.md:159-195](file://SCHEMA.md#L159-L195)

## 架构总览
下图展示知识库的自动化流水线：Sync 检测到 raw/ 更新后触发 Ingest，Ingest 调用 qodercli 按 SCHEMA 规则更新 wiki/，随后 Query 与 Lint 基于 wiki/ 提供答案与健康检查。

```mermaid
sequenceDiagram
participant Cron as "定时任务"
participant Sync as "sync-docs.sh"
participant Raw as "raw/"
participant Ingest as "ingest.sh"
participant Qcli as "qodercli"
participant Wiki as "wiki/"
Cron->>Sync : "每晚22 : 00触发"
Sync->>Raw : "抓取官网文档并对比SHA256"
alt "有更新"
Sync->>Ingest : "自动触发 ingest"
Ingest->>Qcli : "执行全量/增量/健康检查"
Qcli->>Wiki : "按SCHEMA更新页面"
else "无更新"
Sync-->>Cron : "结束"
end
```

图表来源
- [scripts/sync-docs.sh:159-165](file://scripts/sync-docs.sh#L159-L165)
- [scripts/ingest.sh:87-93](file://scripts/ingest.sh#L87-L93)
- [SCHEMA.md:142-195](file://SCHEMA.md#L142-L195)

## 详细组件分析

### Sync API（文档同步）
- 触发条件：定时任务（crontab 22:00）或手动执行。
- 作用范围：Cloud Agents 与 QoderWake 两类产品。
- 行为要点：
  - 从官网按映射路径抓取文档，计算本地与远端 SHA256，仅在内容变化时更新。
  - 若检测到更新，自动触发 ingest。
- URL 模式：基于固定 Base URL 与路径映射，详见脚本中的产品与文档映射表。

章节来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)

### Ingest API（知识编译）
- 触发方式：脚本参数控制（全量 --full、增量（默认）、健康检查 --lint）。
- 输入：raw/ 目录下的 Markdown 文件。
- 输出：wiki/ 目录下的实体、概念、指南与对比页面，更新 index.md 与 log.md。
- 关键流程：
  - 写入优先：先登记来源与日志，再执行编译。
  - SHA256 对比：跳过未变更文件。
  - 两阶段思维：先分析变化，再更新 wiki。
  - 维护交叉引用与索引。
- 与 SCHEMA 的关系：严格遵循页面格式规范、wikilink 规则与来源标注。

章节来源
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SCHEMA.md:142-195](file://SCHEMA.md#L142-L195)

### Query API（知识检索）
- 触发条件：用户向 subagent 提问。
- 流程：
  - 读取 wiki/index.md 定位相关页面。
  - 读取 wiki/ 编译知识回答问题。
  - 若不足，回退 raw/ 文件补充细节。
  - 仍不足则 WebFetch 官网。
  - 回答完成后执行“回写判定”（满足任一即回写）。
- 回写判定（任一满足）：
  - 跨页综合（≥3 个页面内容）。
  - 纠错补充（修正 wiki 错误或补充缺失）。
  - 新话题（wiki 中不存在的概念/实体/操作）。
  - 深度解析（产生超越 raw 的深入分析）。
- 回写执行步骤：按 SCHEMA 页面格式重组、放入对应目录、添加来源与交叉引用、更新 index.md 与 log.md。

章节来源
- [SCHEMA.md:159-195](file://SCHEMA.md#L159-L195)

### Lint API（健康检查）
- 触发方式：脚本参数 --lint 或定期维护。
- 检查维度（6维）：
  - 矛盾（P0）：页面之间冲突说明。
  - 过时（P1）：raw/ 已更新但 wiki 未同步。
  - 孤立（P2）：没有任何入站 [[引用]] 的页面。
  - 缺页（P1）：内容中提到但尚未创建的概念。
  - 断链（P1）：所有 [[link]] 指向不存在的页面。
  - 空白（P2）：内容空洞或无价值。
- 输出：按严重程度分级列出问题并给出修复建议。

章节来源
- [scripts/ingest.sh:49-59](file://scripts/ingest.sh#L49-L59)
- [SCHEMA.md:196-206](file://SCHEMA.md#L196-L206)

### Cloud Agents API（实体与概念）
- 基础信息（来自 SKILL.md 与 raw/overview）：
  - Base URL：https://api.qoder.com/api/v1/cloud
  - 认证：Authorization: Bearer <PAT>
  - 分页：游标分页，after_id / before_id
  - 并发控制：乐观锁 OCC，更新必须携带 version
- 实体与操作（来自 wiki/cloud-agents/entities）：
  - Agent：创建、获取、列表、更新（携带 version）
  - Session：创建、发送消息、取消、事件流
  - Memory Store：持久记忆（Entry 使用 OCC）
  - Environment：运行容器配置
  - Event：实时事件流
  - Skill：领域技能
  - Vault：凭证注入
  - Deployment：部署链路与生产建议
- 概念与机制（来自 wiki/cloud-agents/concepts）：
  - Session 状态机：idle → processing → canceling → archived
  - 乐观并发控制（OCC）：version 校验与 409 冲突处理
  - SSE 事件流：状态变更与执行事件
  - 工具 vs 技能：Tools 原子操作 vs Skills 领域知识模块
- 快速开始（来自 wiki/cloud-agents/guides/quickstart）：
  - 5 步流程：获取 PAT → 创建 Environment → 创建 Agent → 创建 Session → 发消息 + 接收事件流
  - 验证连通性：列出 Agent 返回空数组结构

章节来源
- [SKILL.md:44-49](file://SKILL.md#L44-L49)
- [raw/cloud-agents/overview.md:23-73](file://raw/cloud-agents/overview.md#L23-L73)
- [wiki/cloud-agents/entities/agent.md:29-38](file://wiki/cloud-agents/entities/agent.md#L29-L38)
- [wiki/cloud-agents/entities/session.md:20-78](file://wiki/cloud-agents/entities/session.md#L20-L78)
- [wiki/cloud-agents/concepts/session-lifecycle.md:9-40](file://wiki/cloud-agents/concepts/session-lifecycle.md#L9-L40)
- [wiki/cloud-agents/concepts/occ-versioning.md:23-35](file://wiki/cloud-agents/concepts/occ-versioning.md#L23-L35)
- [wiki/cloud-agents/guides/quickstart.md:15-96](file://wiki/cloud-agents/guides/quickstart.md#L15-L96)
- [wiki/cloud-agents/comparisons/tools-vs-skills.md:9-48](file://wiki/cloud-agents/comparisons/tools-vs-skills.md#L9-L48)

## 依赖分析
- 组件耦合：
  - sync-docs.sh 与 ingest.sh：前者驱动后者，形成“检测-编译”的闭环。
  - SCHEMA.md 与 ingest.sh：前者定义规则，后者强制执行。
  - wiki/* 与 Query：Query 依赖 wiki/index.md 与各实体/概念页面。
- 外部依赖：
  - 官网文档（docs.qoder.com）作为 raw/ 的权威来源。
  - qodercli 作为 ingest 的执行引擎。
- 潜在循环依赖：
  - Query 回写可能创建新页面，进而影响 index.md，但流程中明确要求更新 index.md 与 log.md，避免循环。

```mermaid
graph LR
Sync["sync-docs.sh"] --> Raw["raw/"]
Ingest["ingest.sh"] --> Wiki["wiki/"]
Schema["SCHEMA.md"] --> Ingest
Qcli["qodercli"] --> Ingest
Query["Query 流程"] --> Wiki
Raw --> Sync
```

图表来源
- [scripts/sync-docs.sh:159-165](file://scripts/sync-docs.sh#L159-L165)
- [scripts/ingest.sh:87-93](file://scripts/ingest.sh#L87-L93)
- [SCHEMA.md:142-195](file://SCHEMA.md#L142-L195)

章节来源
- [scripts/sync-docs.sh:159-165](file://scripts/sync-docs.sh#L159-L165)
- [scripts/ingest.sh:87-93](file://scripts/ingest.sh#L87-L93)
- [SCHEMA.md:142-195](file://SCHEMA.md#L142-L195)

## 性能考虑
- 同步效率：
  - 使用 SHA256 对比跳过未变更文件，减少网络与 IO 开销。
  - 建议在夜间低峰时段执行，避免与生产流量冲突。
- 编译效率：
  - 增量 ingest 仅处理变更文件，缩短编译时间。
  - 维护交叉引用与索引，降低 Query 定位成本。
- 查询性能：
  - 优先使用 wiki/ 编译知识，减少 raw/ 与 WebFetch 的回退次数。
  - 合理使用分页 after_id/before_id，避免一次性加载过多数据。
- 并发控制：
  - OCC 机制避免写入冲突，建议在客户端实现重试与合并策略。
- 事件流：
  - 使用 SSE 事件流实时感知状态变化，减少轮询开销。

章节来源
- [scripts/sync-docs.sh:103-114](file://scripts/sync-docs.sh#L103-L114)
- [scripts/ingest.sh:60-80](file://scripts/ingest.sh#L60-L80)
- [raw/cloud-agents/overview.md:59-73](file://raw/cloud-agents/overview.md#L59-L73)
- [wiki/cloud-agents/concepts/occ-versioning.md:9-14](file://wiki/cloud-agents/concepts/occ-versioning.md#L9-L14)

## 故障排除指南
- Ingest 中途失败：
  - 检查 wiki/inbox.md 的 pending/processing 状态条目。
  - 检查 wiki/log.md 未关闭的“⏳ 进行中”记录。
  - 判断中断点：仅写入 inbox → 从 SHA256 检测继续；已蒸馏未更新 index → 从步骤 4 继续；无法确定 → 标记 [failed] 通知用户。
- 写入并发冲突（409 conflict_error）：
  - 重新 GET 获取最新 version，合并变更后用新 version 重试。
  - 缺少 version → 400 invalid_request_error。
- Query 回写判定：
  - 纯 raw 内容直接转述或一问一答式简单查询不回写。
  - 回答内容已存在 wiki 中避免重复。
- 错误恢复协议：
  - 设计为单 agent 单 session 操作，若发现非本 session 的最近变更 → 暂停写入并报告用户。

章节来源
- [AGENTS.md:71-87](file://AGENTS.md#L71-L87)
- [wiki/cloud-agents/concepts/occ-versioning.md:23-35](file://wiki/cloud-agents/concepts/occ-versioning.md#L23-L35)
- [SCHEMA.md:170-195](file://SCHEMA.md#L170-L195)

## 结论
Qoder 知识库通过 Sync/Ingest/Query/Lint 四大能力，实现了从原始文档到结构化知识再到可检索答案的完整闭环。开发者可依据本文档的 HTTP 方法、URL 模式、认证方式与错误处理策略，结合性能优化建议，稳定地集成 Cloud Agents API 并在生产环境中持续维护知识库质量。

## 附录

### API 规范摘要（Cloud Agents）
- 基础信息
  - Base URL：https://api.qoder.com/api/v1/cloud
  - 认证：Authorization: Bearer <PAT>
  - 分页：after_id / before_id
  - 并发控制：OCC，更新携带 version
- 实体与操作
  - Agent：创建、获取、列表、更新（携带 version）
  - Session：创建、发送消息、取消、事件流
  - Memory Store：持久记忆（Entry 使用 OCC）
  - Environment：运行容器配置
  - Event：实时事件流
  - Skill：领域技能
  - Vault：凭证注入
  - Deployment：部署链路与生产建议
- 快速开始
  - 5 步流程：获取 PAT → 创建 Environment → 创建 Agent → 创建 Session → 发消息 + 接收事件流
  - 验证连通性：列出 Agent 返回空数组结构

章节来源
- [SKILL.md:44-49](file://SKILL.md#L44-L49)
- [raw/cloud-agents/overview.md:23-73](file://raw/cloud-agents/overview.md#L23-L73)
- [wiki/cloud-agents/entities/agent.md:29-38](file://wiki/cloud-agents/entities/agent.md#L29-L38)
- [wiki/cloud-agents/entities/session.md:20-78](file://wiki/cloud-agents/entities/session.md#L20-L78)
- [wiki/cloud-agents/guides/quickstart.md:15-96](file://wiki/cloud-agents/guides/quickstart.md#L15-L96)

### 测试与回归
- 回归测试用例覆盖 Agent 配置与版本控制、Session 生命周期、SSE 事件流、Memory Store、权限模型、多 Agent 协作、容器沙箱、Vault、文件操作、快速入门与排障等主题。
- 建议在集成过程中参考阈值与关键词，确保功能稳定性与覆盖率。

章节来源
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)