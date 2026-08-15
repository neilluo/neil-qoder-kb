# Managed Agents（多 Agent 线程模型）

> 一个 Agent 以协调者（coordinator）身份，通过 [[session]] 内的多线程把子任务并行或串行委派给 child Agent。建立在 Session Thread 模型之上。

## 概述

Managed Agents 让一个 coordinator Agent 通过自动注入的控制工具派发子任务给 child Agent，形成多 Agent 协作。本页说明 coordinator/child 的配置方式、Session Thread 的产生与状态流转、以及事件流中如何区分不同 Thread 的输出。

## 核心概念

| 概念 | 说明 |
|------|------|
| Coordinator | 协调者线程，每个 Session 唯一，使用创建时指定的 Agent，负责编排分派 |
| Child thread | 子线程，由 coordinator 用工具创建，绑定 `multiagent.agents` 花名册中的 Agent，独立执行并通过 `send_to_parent` 回报 |
| Session Thread | 线程实体（`sthr_`，`type:"session_thread"`），含 `parent_thread_id`、独立 Agent 快照与状态（running/idle/rescheduling/terminated） |
| Mailbox | CAS 内部线程间消息队列，按目标线程状态自动分发 |

## 配置

在 Agent 设 `multiagent`（同时 `tools` 须含 `agent_toolset_20260401`）：

```
"multiagent": {
  "type": "coordinator",
  "agents": [ {"type":"agent","id":"agent_xxx","name":"Research"}, {"type":"self"}, "agent_yyy" ]
}
```

`agents` 花名册 1–20 个唯一条目，支持对象（`type:"agent"` 引用他人 / `type:"self"` 引用自身）或字符串简写。

## 自动注入的控制工具

**Coordinator**：
- `create_agent`（`agent_id`,`agent_name?`,`task`）——创建子线程并发送初始任务，立即返回线程 ID（非阻塞）
- `Agent`（`agent_id`,`prompt`）——委派并**同步等待**子 Agent 结果（阻塞）
- `send_to_agent`（`thread_id`,`message`）——向已存在子线程发后续消息
- `list_agents`——列出子线程状态、待处理消息数与花名册

**Child**：`send_to_parent`（`message`）——回报结果，调用后子线程变 `idle`。

## 线程事件

`session.thread_created`、`session.thread_status_running`/`_idle`/`_rescheduled`/`_terminated`、`agent.thread_message_sent`（coordinator→child）、`agent.thread_message_received`（child→coordinator）。均带 `session_thread_id`，可用列出/流式 thread 事件接口按线程筛选。

### 线程状态事件带 `agent_name`

线程状态事件的实际 payload（取自 `stream-thread-events.md` 示例）：

```json
{
  "id": "evt_c3d4e5f6a7b8c9d0",
  "type": "session.thread_status_idle",
  "agent_name": "my-agent",
  "session_thread_id": "sthr_019f00000000000000000000000002bb",
  "stop_reason": {"type": "end_turn"},
  "processed_at": "2026-06-15T08:02:01.000Z"
}
```

这里的 **`agent_name` 是下文「Thread 对象字段矛盾」的关键补充**：`name`、`role`、`stop_reason` 虽然已从 **Thread 对象**上移除，但线程**状态事件**仍携带 `agent_name` 与 `stop_reason`。因此「哪个 Agent 在哪个线程、因何停下」应从事件流读，而不是从 Thread 对象读。

## Thread API 契约

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/api/v1/cloud/sessions/{sid}/threads` | 列出线程。**协调器主线程排在子线程之前** |
| GET | `/api/v1/cloud/sessions/{sid}/threads/{tid}` | 获取单个线程 |
| GET | `/api/v1/cloud/sessions/{sid}/threads/{tid}/events` | 列出该线程范围的公开事件（游标分页） |
| GET | `/api/v1/cloud/sessions/{sid}/threads/{tid}/stream` | SSE 流。**路径是 `/stream`，不是 `/events/stream`** |
| POST | `/api/v1/cloud/sessions/{sid}/threads/{tid}/archive` | 归档子线程 |

`thread_id` 前缀确认为 **`sthr_`**（`type:"session_thread"`）。404 文案区分两类对象：`Session '<sess_...>' was not found.` 与 `Session thread '<sthr_...>' was not found.`

### 分页能力逐层递减（易踩坑）

| 参数 | 列出线程 | 列出 **Thread** 事件 | 列出 **Session** 事件 |
|------|---------|-------------------|--------------------|
| `limit`（默认 20，1–100） | ✓ | ✓ | ✓ |
| `page` | ✓ | ✓ | ✓ |
| `before_id` / `after_id` | **✗** | ✓ | ✓ |
| `order`（`asc`/`desc`） | **✗** | **✗** | ✓ |
| `types` 过滤 | **✗** | **✗** | ✓ |
| `created_at[gt\|gte\|lt\|lte]` | **✗** | **✗** | ✓ |

所以：要按类型或时间筛选线程事件，只能拉 **Session 级** list events（带 `types`）再按 `session_thread_id` 在客户端分组；Thread 级接口做不到。三个列表响应包层一致：`data` + `has_more` + `first_id` + `last_id` + `next_page`。

### Thread 事件流 vs Session 事件流

Thread 流只推送**单个线程范围**的事件，Session 流推送**全 Session**（所有线程）的事件。关键差异：Thread 流**不支持 `event_deltas[]`**（无 `event_start`/`event_delta` 增量帧，只能收到 buffered 整条消息）；且它对坏 `Last-Event-ID` 一律返 **400**（包括事件不存在、已归档、非公开、**不属于该 thread**），而 Session 流对「事件不存在」返 404。完整对照见 [[sse-event-stream]]。

实践选型：需要**逐字流式 UI** → 只能用 Session 流（按 `session_thread_id` 自行分路）；只需跟踪某个子任务的结果 → 用 Thread 流，噪声更低。

### 归档子线程

`POST /threads/{tid}/archive` 返回归档后的 Thread 对象（`status:"terminated"` + 非空 `archived_at`，内嵌完整 Agent 快照）。

| HTTP | type | 触发条件 |
|------|------|---------|
| 401 | `authentication_error` | PAT 无效或过期 |
| 404 | `not_found_error` | Session 或 thread 不存在 |
| 409 | `invalid_request_error` | **协调器主线程不可归档**、线程不在 `idle` 状态，或其它版本/状态冲突 |

⚠️ **409 三种原因共用同一文案 `"Version or state conflict."`**，无法从错误体区分。官方给出的定位手法是回读 `GET /threads/{tid}` 看 `status`：非 `idle` 就先等子线程跑完（或 `user.interrupt` 带 `session_thread_id`），`parent_thread_id == null` 则说明误归档了主线程。错误体格式见 [[api-conventions]] 与 [[occ-versioning]]。

> 「协调器主线程不可归档」官文措辞为「**当前** CAS 返回 409」，属于实现限制而非永久语义 —— 要终结主线程请归档/删除整个 [[session]]。

### Thread 对象字段

| 字段 | 说明 |
|------|------|
| `id` / `type` | `sthr_` 前缀 / `"session_thread"` |
| `session_id` | 所属 Session |
| `parent_thread_id` | 父线程；**协调器主线程为 `null`**（判定主/子的可靠依据） |
| `agent` | 该线程的 Agent 快照，同 Session 嵌入 agent 裁剪规则，**额外去掉 `multiagent` 字段**（子线程只带自己的快照） |
| `status` | `running` / `idle` / `rescheduling` / `terminated` |
| `stats` | **当前实现恒为 `null`**（不要指望从线程拿到耗时统计） |
| `archived_at` | 归档时间，未归档为 `null` |
| `created_at` / `updated_at` | — |

## 生命周期与限制

发 `user.message` → CAS 建 coordinator 线程 → 模型调 `create_agent`/`Agent` → 建 child 线程入队 → child 加载自身 Agent 快照执行 → `send_to_parent` 回报 → coordinator 综合 → **所有线程停止后 Session 回 `idle`**。

限制：每 Agent ≤20 个子 Agent 条目；每 Session ≤25 并发线程（含 coordinator）。

## Thread 对象字段的矛盾

> ⚠️ **[disputed] 2026-08-15**：`api/sessions/schemas.md` 明确声明「Thread 响应**不再包含**旧字段 `agent_id`、`agent_version`、`name`、`role`、`stop_reason`、`created_by_tool_use_id` 或 `usage`」；而叙事页 `managed-agents.md` 仍在描述 Session Thread 含 `role`。
>
> **以 schema 为准**：不要再从 Thread 对象读取上述字段。判定 coordinator/child 角色请改用线程事件关系（`agent.thread_message_sent` / `_received` 的方向）与父子关系推导。旧集成如依赖 `thread.role` 分支，需尽快迁移。
>
> 🔧 **2026-08-15 补充迁移路径**（不推翻旧结论，只补齐手法）：
> - 代替 `role` → 用 `parent_thread_id == null` 判协调器，或直接依赖 list-threads 的「主线程排在子线程之前」排序保证
> - 代替 `name` → 用线程状态事件的 **`agent_name`**（见上文），或 `thread.agent.name`
> - 代替 `stop_reason` → 用 `session.thread_status_idle` 事件的 `stop_reason`
> - 代替 `usage` → 线程级无用量；只有 Session 级 `usage.total_credits` 与 `span.model_request_end.model_usage`（见 [[ca-billing]]）

## 交叉引用

- [[agent]] — `multiagent` 配置与 agent 花名册
- [[session]] — 线程运行在 Session 内；[[event]] — thread 事件
- [[sse-event-stream]] — Thread 流与 Session 流的完整差异与重连契约
- [[session-lifecycle]] — 线程状态与 Session 状态的关系
- [[occ-versioning]] — 409 版本/状态冲突的统一文案
- [[ca-billing]] — 线程无 usage，计费只在 Session 级
- [[webhook]] — `session.thread_*` 事件；[[api-conventions]] — `sthr_` 前缀

## 来源

- raw/cloud-agents/managed-agents.md（multiagent 配置与控制工具）[official-docs] 2026-08-15
- raw/cloud-agents/api/agents/schemas.md（multiagent 花名册）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/schemas.md（Session Thread 对象字段与已移除字段）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/list-threads.md（主线程排序保证、仅 limit/page 分页）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/get-thread.md（`sthr_` 前缀、404 双文案）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/list-thread-events.md（thread 事件分页参数集小于 Session 级）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/stream-thread-events.md（`/stream` 路径、`agent_name` 字段、坏游标 400）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/archive-thread.md（主线程 409、统一冲突文案、归档后 `terminated`）[official-docs] 2026-08-15
