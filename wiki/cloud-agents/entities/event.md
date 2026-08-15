# Event（事件流）

> [[session]] 中产生的实时事件。客户端通过 Events API 发送输入事件，通过 SSE 流或历史列表读取公开事件；事件是按 `type` 变化的 JSON 对象。

## 概述

事件对象通用字段：`id`（`evt_` 前缀）、`type`、`session_id`、`processed_at`（部分 agent 生成/增量事件可能缺失，按可选处理）。不同 `type` 携带不同 payload（`content`、`input`、`name`、`tool_use_id`、`rubric`、`stop_reason`、`error`、`usage` 等）。

## 客户端可发送事件

`POST /api/v1/cloud/sessions/{session_id}/events`（`Content-Type: application/json` 必填）。请求体只有一个字段：

| 字段 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `events` | array | **是** | **非空**事件对象数组（可一次提交多条） |

只接受以下 7 种类型：

| 类型 | 必填 | 说明 |
|------|------|------|
| `user.message` | `content` | 非空 content block 数组（text/image/document）。**异步**触发 Agent 执行，输出靠 list / stream 读 |
| `user.interrupt` | — | 中断当前处理；`session_thread_id` 可选，省略时响应回显 `null` |
| `user.tool_confirmation` | `tool_use_id`, `result` | `result`=`allow`/`deny`；**`deny_message` 仅在 `result="deny"` 时允许传入**，见 [[permission-model]] |
| `user.tool_result` | `tool_use_id` | self-hosted worker 回传内置工具结果；`content` 可选（传则必须是 content block 数组），`is_error` 可选 |
| `user.custom_tool_result` | `custom_tool_use_id` | 回传客户端自定义工具结果；`content` / `is_error` 同上 |
| `user.define_outcome` | `description`, `rubric` | `rubric` 为 `{"type":"text","content":...}` 或 `{"type":"file","file_id":"file_..."}`，**不允许多余字段**；`max_iterations` 可选但必须是 **1–20 的整数**；`outcome_id`（`outc_` 前缀）**由服务端生成，客户端不可传** |
| `system.message` | `content` | 非空**文本** content block 数组。**每请求最多一条**，且必须是 batch 的**最后一个**事件，紧跟在 `user.message` / `user.tool_result` / `user.custom_tool_result` 之后 |

> ⚠️ `content` **不支持字符串形式**，必须传 content block 数组。传字符串 → 400 `"Field 'content' must be a non-empty array of content blocks."`

成功返回 **200**，体为 `{"data":[...]}`，元素是已创建的公开 Event 对象（带 `id` 与 `processed_at`）。

### 发送错误码

| HTTP | type | 触发条件 |
|------|------|---------|
| 400 | `invalid_request_error` | `events` 为空、类型不支持、缺必填字段、content block 非法或使用旧字段 |
| 401 | `authentication_error` | PAT 无效或过期 |
| 404 | `not_found_error` | Session **或 pending action** 不存在（如 `tool_use_id` 已失效） |
| 409 | `invalid_request_error` | Session 正在处理某个 turn，或其他状态冲突。**`type` 是 `invalid_request_error`，不是 `conflict_error`** |

> **幂等性属官方未记载项**：raw 未定义任何幂等键（无 `Idempotency-Key` 之类），也未说明重复 POST 相同体是否去重。网络重试前应先用 List Events 确认上一次是否已写入，否则有重复投递风险。

## 历史读取（List Events）

`GET /api/v1/cloud/sessions/{session_id}/events` —— 游标分页，是 2026-08-24 变更后**读历史的唯一正途**（SSE 不再回放）。

| 参数 | 说明 |
|------|------|
| `limit` | 默认 **20**，范围 **1–100**；>100 → 400 |
| `page` | 上一次响应 `next_page` 的不透明游标；与 `before_id`/`after_id` **互斥** |
| `before_id` / `after_id` | 按事件 ID 定位前/后；与 `page` 及彼此**互斥** |
| `order` | `asc`（**默认**）或 `desc` —— 注意与 `GET /sessions` 列表默认 `desc` 相反 |
| `types` | string 或数组。**无法识别的类型被静默忽略**——不报错，只是结果里没匹配项（拼错事件名会得到“空列表”而非 400） |
| `created_at[gt\|gte\|lt\|lte]` | RFC 3339 时间过滤，四个比较符齐全 |

响应包含 `data`、`has_more`、`first_id`、`last_id`、`next_page`（无更多时为 `null`）。错误码：400（`limit` 非正整数 / `order` 非法 / 时间戳非法 / `page` 与 `before_id`、`after_id` 同时传）、401、404。

> ⚠️ 该路径带 `Accept: text/event-stream` 会**切换成 SSE 流**而不返回 JSON；需分页时传 `Accept: application/json` 或省略。见 [[sse-event-stream]]。

## 公开事件类型（list / stream 可见）

- **user.***：message / interrupt / tool_confirmation / tool_result / custom_tool_result / define_outcome
- **agent.***：message / thinking / tool_use / tool_result / custom_tool_use / mcp_tool_use / mcp_tool_result / thread_message_sent / thread_message_received / thread_context_compacted
- **session.***：status_running / status_idle / status_rescheduled / status_terminated / error / updated / deleted / thread_created / thread_status_running / thread_status_idle / thread_status_rescheduled / thread_status_terminated
- **span.***：model_request_start / model_request_end / outcome_evaluation_start / _ongoing / _end

`agent.thinking` 只作"暂停推理"标记，不暴露思考内容。`session.status_idle` 携带 `stop_reason`（如 `{"type":"end_turn"}` 或 `{"type":"requires_action","event_ids":[...]}`）。

## span.model_request_end 的消耗归因

该事件携带 `model_usage`，可用于逐次模型调用的 Credits 归因：

```json
{ "model_usage": { "credits": 1.25 } }
```

`credits` **向下取整，最多 2 位小数**。计费维度与成本控制见 [[ca-billing]]。实践上可在 SSE 流中累加本字段做实时预算监控。

## 增量流式帧

开启后（`event_deltas[]` 参数 / Forward 的 `incremental_streaming_enabled`），`agent.message` 以 `event_start` 开始，随后一个或多个 `event_delta`（`delta.type:"content_delta"`，含 `index` + text 片段）；`agent.thinking` 只有 `event_start`。同一事件的 SSE `id:`、`event_start.event.id`、各 `event_delta.event_id` 与最终 buffered 事件 `id` 相同。**buffered 事件是权威结果**；`event_start`/`event_delta` 为 stream-only，不入历史。详见 [[sse-event-stream]]。

> ⚠️ **2026-08-24 起**：不带 `Last-Event-ID` 新建 SSE 连接不再回放历史事件，历史必须改用 List Events 拉取。破坏性变更详情与适配方法见 [[sse-event-stream]]。

## 交叉引用

- [[session]] — 事件的产生与消费主体
- [[sse-event-stream]] — SSE 流机制与断线重连
- [[webhook]] — 生命周期事件的 HTTP 推送（对照事件目录）
- [[permission-model]] — `agent.tool_use` 的 `evaluated_permission` 与确认流程
- [[managed-agents-threading]] — thread 相关事件
- [[outcome-rubric]] — `user.define_outcome` 与 outcome 评估 span
- [[ca-billing]] — `span.model_request_end.model_usage.credits` 的计费含义

## 来源

- raw/cloud-agents/events-stream.md（Event 结构、`model_usage`）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/schemas.md（Event 结构、`model_usage`）[official-docs] 2026-08-15
- raw/cloud-agents/sse-initial-connection-behavior-change.md [official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/send-event.md（`events` 请求体、`deny_message` 使用前提、`max_iterations` 1–20、`outcome_id` 服务端生成、`system.message` 排序限制、409 的 type）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/list-events.md（分页与过滤参数、`types` 静默忽略、响应字段）[official-docs] 2026-08-15
