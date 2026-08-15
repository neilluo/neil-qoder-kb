# Session 状态机

> [[session]] 的生命周期状态与流转规则，以及 cancel、归档、终态的语义。

## 概述

Session 从创建到终止的状态机：`idle` / `running` / `requires_action` / `rescheduled` / `terminated`，以及归档与删除的边界。本页给出状态枚举、典型流转路径、cancel 与 interrupt 的语义差异，以及各状态下允许的操作。

## 状态

`status` 字段取以下值之一：

| 状态 | 说明 | 可流转到 |
|------|------|---------|
| `idle` | 空闲，可发送消息 | `running` / `rescheduling` / `terminated` |
| `running` | Agent 正在处理 turn | `idle` / `rescheduling` / `terminated` |
| `rescheduling` | 底层运行时重新调度中，期间不可用，恢复后回 `idle` | `idle` / `terminated` |
| `canceling` | cancel 端点确认时返回的**瞬态**状态（非持久化） | 中断完成后回 `idle` |
| `terminated` | 已终止（**终态**） | — |

两个生命周期标记不在 `status` 中：
- **archived**：由非空 `archived_at` 表达；`status` 本身**不会**变成 `archived`——Session 仍可读取，但拒绝新事件。
- **cancel 响应**：`POST /sessions/{id}/cancel` 响应体固定 `{"status":"canceling"}`，只是响应结构，非持久状态。

## 典型流转

```
创建 → idle → (user.message) → running → (本轮完成) → idle → ...
              running → (cancel) → 中断当前 turn → idle（可复用）
              → archived(archived_at) / terminated（终态，不可恢复）
```

## Cancel 语义

`POST /api/v1/cloud/sessions/{session_id}/cancel`（无请求体，只需 `Authorization`）。

| 对象状态 | HTTP | 行为 |
|---------|------|------|
| `running` | **202 Accepted** | 中断当前 turn；`canceling` → 中断完成后**自动回到 `idle`** |
| `idle` | **200 OK** | 幂等 no-op，状态不变 |
| 已归档 / 不存在 | **404** `not_found_error` | 已归档 Session 归为 404，**不是 409** |

cancel 后 Session 仍可复用：直接发下一条 `user.message` 开始新 turn。

### 响应是三字段轻量体，`status` 不可用作判据

```json
{
  "id": "sess_019ef30a4f0275678965d496ab542ef0",
  "type": "session",
  "status": "canceling"
}
```

两个坑：

1. **响应不是完整 Session 对象**——只有 `id` / `type` / `status` 三个字段，没有 `agent`、`resources`、`usage` 等。把它当完整 Session 反序列化会报错或把本地缓存覆盖成空对象。
2. **`status` 两种情况都固定返 `"canceling"`**，包括对 `idle` 的 no-op。因此**不能用 `status` 判断是否真的取消了东西，只能看 HTTP 状态码**：202 = 已触发中断，200 = 空操作。

### 幂等与不可逆性

- **幂等**：重复调用安全，第二次赶上 `idle` 就退化为 200 no-op，不报错也不会重复中断。
- **不是终态、不不可逆**：cancel 只终结**当前 turn**，不终结 Session。不可逆的只有归档、删除与 `terminated`。
- **已产生的事件不回滚**：被中断 turn 已写入的事件与已计录的 credits 照旧保留（见 [[ca-billing]]）。
- `canceling` 是**瞬态、非持久化**：轮询 Session 或监听 `session.status_idle` 事件才能拿到最终状态，不要尝试轮询到 `canceling` 作为确认信号。
- cancel **未定义 409**：状态冲突不会以 409 形式出现（对比 send-event 向 `running` 发消息的 409）。

### cancel vs user.interrupt

| 手法 | 层级 | 适用 |
|------|------|------|
| `POST /cancel` | Session 级（整个 turn） | 不关心线程，直接停本轮 |
| `user.interrupt` 事件 | 可带 `session_thread_id` 精确到**单个线程** | 多 Agent 场景下只停某个子线程，见 [[managed-agents-threading]] |

## 常见坑：向 running 发消息 → 409

向 `running` 的 Session 发 `user.message` 返回 **HTTP 409**（`"Session is currently processing a turn. Cancel the current turn or wait for completion."`）。应等待 `session.status_idle` 事件后再发，或先 cancel。

⚠️ 该 409 的错误 `type` 是 **`invalid_request_error`，不是 `conflict_error`** —— 按 `type` 分支的客户端会把它误归为「参数错」而不重试，应同时判 HTTP 码。见 [[event]] 与 [[api-conventions]]。

## 状态相关端点的 HTTP 码速查

| 操作 | 目标状态 | 结果 |
|------|---------|------|
| `POST /cancel` | `running` | 202 |
| `POST /cancel` | `idle` | 200 no-op |
| `POST /cancel` | 已归档 | 404 |
| `POST /events`（`user.message`） | `running` | 409 `invalid_request_error` |
| `POST /threads/{tid}/archive` | 非 `idle` 子线程 | 409 `"Version or state conflict."` |
| `POST /threads/{tid}/archive` | 协调器主线程 | 409（同一文案，无法区分原因） |
| `POST /resources` | 已归档 / 已终止 Session | 409 `invalid_request_error` |

## 交叉引用

- [[session]] — 状态字段所属实体
- [[event]] — `session.status_*` 状态事件与 `user.interrupt`；[[sse-event-stream]] — 实时监听状态
- [[managed-agents-threading]] — Thread 有独立的 running/idle/rescheduling/terminated 状态与归档 409
- [[ca-billing]] — 被取消 turn 已产生的 credits 不回滚
- [[api-conventions]] — 409 冲突约定

## 来源

- raw/cloud-agents/sessions.md [official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/schemas.md [official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/cancel.md（202/200 区分、三字段轻量响应、`status` 恒为 `canceling`、已归档返 404、无 409）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/send-event.md（409 文案与 `invalid_request_error` 类型）[official-docs] 2026-08-15
