# SSE 事件流

> 通过 Server-Sent Events 实时接收 [[session]] 的公开事件；支持增量流式（`event_start`/`event_delta`）与 `Last-Event-ID` 断线重连。**2026-08-24 起不带游标建连不再回放历史事件（破坏性变更）**。

## 概述

SSE 事件流是观测 Session 执行过程的主通道：建连后按序推送 agent/session/span 等事件，支持 `Last-Event-ID` 续传与增量 delta。**2026-08-24 起初始连接行为发生破坏性变更**（不带游标建连不再回放历史），已有客户端必须适配，详见下节。

## ⚠️ 初始连接行为变更（2026-08-24 生效）

官方于 2026-08-10 公告，**2026-08-24 00:00（UTC+8）** 生效。这是排障高频问题：升级后「建连就能拿到刚才的消息」的假设不再成立。

### 变更前 vs 变更后

| 场景 | 变更前 | 变更后 |
| --- | --- | --- |
| 建连**不带** `Last-Event-ID` | 回放该 Session/Thread 的历史事件，再接实时流 | **从建连时刻的流末尾开始**，只推送建连之后产生的新事件；连最新一条历史事件也不补发 |
| 建连**带** `Last-Event-ID` | 从该 ID 之后续传 | **不变**（续传语义完全保留） |

### 受影响接口

| 接口 | 是否受影响 |
| --- | --- |
| `GET /api/v1/cloud/sessions/{session_id}/events/stream` | 是 |
| `GET /api/v1/cloud/sessions/{session_id}/threads/{thread_id}/stream` | 是 |
| 两个 List Events 接口以 `Accept: text/event-stream` 方式使用时 | 是 |
| List Events 的 JSON 分页读取 | 否 |
| `POST /api/v1/cloud/sessions/{session_id}/events`（投递事件） | 否 |

已建立的存量连接不受影响；变更只作用于生效时间之后**新建**的连接。

> 📌 **权威 API 参考页对此保持沉默**：`api/sessions/stream-events.md` 只描述 `Last-Event-ID` 的续传语义，**通篇未提及**「不带游标建连是否回放历史」。因此 2026-08-24 行为的唯一来源仍是变更公告页——两者**不矛盾**（API 页未作相反陈述），但也**不能拿 API 页反证回放行为仍存在**。

### 哪些客户端实现会坏

1. **靠新建 SSE 连接来拿历史** —— 把 stream 当历史读取接口用，不调 List Events。升级后首屏为空。
2. **先发消息再建无游标连接补收** —— 先 `POST events` 触发一轮响应，再建连接期望「补收」这轮已经开始产生的事件。升级后建连前产生的事件永久丢失。
3. **断线后不带游标重连** —— 重连期间产生的事件出现空洞，且不会被后续帧补齐。

### 如何适配

1. 历史事件改用 **List Events** 拉取（JSON 分页），不要依赖 stream 回放。
2. SSE 只负责实时增量；**持续记录收到的最新事件 ID**。
3. 断线重连必须带 `Last-Event-ID`，并按事件 ID 做**幂等去重**（重连可能重叠推送）。
4. 需要完整接收某次操作的全部事件时，**先确认 SSE 连接已建立**，再触发该操作（`POST events`）——不要反序。

## 连接（权威 API 契约）

```
GET /api/v1/cloud/sessions/{session_id}/events/stream
Authorization: Bearer $QODER_PAT      # 必填
Accept: text/event-stream             # 可选
Last-Event-ID: evt_xxx                # 可选，唯一的续传游标
```

| 传参位置 | 名称 | 说明 |
|---------|------|------|
| path | `session_id` | `sess_` 前缀 |
| **header** | `Last-Event-ID` | 续传游标。**只有请求头这一种传法** |
| query | `event_deltas[]` | 可重复传；**仅允许** `agent.message`、`agent.thinking`；只对当前连接生效 |

默认在响应生成完成后以完整公开事件（buffered 事件，如 `agent.message`）输出并写入历史，每条含 `id:`、`event:`、`data:`；`id:` 即可用作续传游标。模型请求边界按 `span.model_request_start` / `_end` 输出（见 [[event]]）。

### 游标只能走 header，没有查询参数版

stream 端点**不接受任何游标类查询参数**——`after_id` / `before_id` / `page` / `order` / `types` / `created_at[...]` 全部只属于 JSON 版 `GET /sessions/{id}/events`。与 2026-08-24 变更叠加后的硬结论：**建连时刻之前的事件，只有 `Last-Event-ID` 续传和 List Events 分页两条路，没有第三条**。

⚠️ **同路径族陷阱**：`GET /sessions/{id}/events` 带 `Accept: text/event-stream` 会**切换成 SSE 流**，而不是返回 JSON 分页。需要 JSON 分页时显式传 `Accept: application/json` 或省略该头。

### heartbeat 的两种记载 [disputed]

| 来源 | 记载形态 | 间隔 |
|------|---------|------|
| `api/sessions/stream-events.md`、`stream-thread-events.md`（API 参考） | **`: heartbeat` 注释行**（SSE comment） | 只说「定期」 |
| `quickstart.md`（快速开始示例） | **具名事件** `event: heartbeat` + `data: {}`，且无 `id:` 行 | **约 15 秒** |

两种形态对客户端解析器要求不同：comment 行被多数 SSE 库静默丢弃，具名事件则会进入 `onmessage` / 事件分发回调。**稳妥做法是两者都容忍**——忽略 comment 行，同时对 `event == "heartbeat"` 且无 `id:` 的帧不更新本地游标。15 秒仅 quickstart 单一来源，按参考值对待。

### 超时与连接上限（官方未记载）

raw 层未给出 SSE 空闲超时、单连接最长时长或并发连接数上限，只有 heartbeat 保活一项。**不要假设连接可无限期保持**，客户端应自带断线重连（带游标）逻辑。

## 增量流式（Event Delta）

用 `event_deltas[]` 参数按类型开启（可重复传两种）：

```
GET .../events/stream?event_deltas[]=agent.message&event_deltas[]=agent.thinking
```

- `agent.message`：先 `event_start`，随后一个或多个 `event_delta`（`delta.type:"content_delta"`，含 `index` + `{type:"text",text}`）
- `agent.thinking`：只有 `event_start`（不暴露思考内容）
- 同一事件的 SSE `id:`、`event_start.event.id`、各 `event_delta.event_id`、最终 buffered 事件 `id` **完全相同**
- `event_start`/`event_delta` 是 stream-only，不入历史；**buffered 事件是权威结果**
- 该选项只对当前连接生效；Thread event stream 不支持

典型顺序：`span.model_request_start → event_start(thinking) → agent.thinking → event_start(message) → event_delta... → agent.message → span.model_request_end`。

## Last-Event-ID 重连

变更后 `Last-Event-ID` 是获取「连接建立前事件」的**唯一** stream 途径（历史仍应走 List Events）。

- 普通 buffered 事件：从该 ID 之后继续
- 在途 delta：游标在当前 `event_start` 之前且 message 仍在生成 → 重放该 message 的 `event_start` + 历史 delta 再续新；游标等于 `event_start.event.id` 且仍在生成 → 只输出新 delta；message 已完成 → 不重放 delta
- 需完整重建仍在生成的事件时，回退到该事件 `event_start` 之前最近的 buffered 事件 ID，清空本地部分状态重新处理

上述三条重连规则已由 `api/sessions/stream-events.md` 作为 API 契约确认，与本页原有记载**一致**（无出入）。补充要点：`event_start` / 各 `event_delta` / 最终 buffered 事件**共用同一个事件 ID**，因此重连后必须按事件 ID 幂等合并，不能按帧序号累加。

## 错误码（两个 stream 端点）

| HTTP | type | 触发条件 |
|------|------|---------|
| 400 | `invalid_request_error` | `Last-Event-ID` 指向已归档或非公开（内部）事件；`event_deltas[]` 含不支持的值 |
| 401 | `authentication_error` | PAT 无效或过期 |
| 404 | `not_found_error` | Session 不存在；**Session 级 stream 还把「`Last-Event-ID` 引用的事件不存在」也归为 404** |

⚠️ **两个 stream 端点对「游标事件不存在」判定不一致**（两页均为 official-docs）：

| 端点 | 游标事件不存在 | 游标已归档 / 非公开 | 游标不属于该 thread |
|------|--------------|------------------|-------------------|
| `/events/stream`（Session） | **404** `not_found_error` | 400 | — |
| `/threads/{tid}/stream`（Thread） | **400** `invalid_request_error` | 400 | 400 |

客户端重连兜底**不能只判 404**：坏游标在 Session 流可能得 404、在 Thread 流得 400。两者都应触发同一降级路径——丢弃本地游标 → List Events 重建历史 → 无游标建连接实时流。

## 与 Thread 事件流的区别

| 维度 | Session 事件流 | Thread 事件流 |
|------|--------------|--------------|
| 路径 | `/sessions/{id}/events/stream` | `/sessions/{id}/threads/{tid}/stream`（**是 `/stream`，不是 `/events/stream`**） |
| 事件范围 | 全 Session（含所有线程的事件） | 仅该线程范围内的事件 |
| `event_deltas[]` 增量帧 | 支持 | **不支持**（无 `event_start`/`event_delta`） |
| `Last-Event-ID` | 支持 | 支持，但游标必须属于该 thread，否则 400 |

线程语义与 `agent_name` 字段见 [[managed-agents-threading]]。

## 连接生命周期

- `session.status_idle` = 当前 turn 结束，连接保持等待下一轮
- `session.status_terminated` / `session.deleted` = 终态，停止重连
- `session.status_rescheduled` = 临时信号，可能短暂断开后自动恢复

## 历史与 Webhook

历史/分页用 `GET /sessions/{id}/events?limit=20&order=desc`（响应含 `data` + `next_page`）。若偏好推模型而非拉流，见 [[webhook]]。

## 交叉引用

- [[event]] — 事件对象与完整公开类型
- [[session]] / [[session-lifecycle]] — 状态事件语义
- [[permission-model]] — `requires_action` 与工具确认
- [[webhook]] — HTTP 推送替代方案
- [[managed-agents-threading]] — Thread 事件流

## 来源

- raw/cloud-agents/sse-initial-connection-behavior-change.md [official-docs] 2026-08-15
- raw/cloud-agents/events-stream.md（delta 帧）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/schemas.md（delta 帧）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/stream-events.md（SSE 权威契约：`Last-Event-ID` 为请求头、无游标查询参数、`event_deltas[]` 枚举、重连三规则、错误码）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/stream-thread-events.md（Thread 流路径与坏游标一律 400）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/list-events.md（`Accept: text/event-stream` 会把 List 切换为 SSE）[official-docs] 2026-08-15
- raw/cloud-agents/quickstart.md（heartbeat 具名事件形态与 15 秒间隔，[disputed] 一方）[official-docs] 2026-08-15
