# Outcome / Rubric（成功标准）

> 通过 `user.define_outcome` 事件向 [[session]] 声明期望结果与评判标准（Rubric），驱动 Agent 迭代直至达标；评估结果记录在 Session 的 `outcome_evaluations` 中。

## 概述

Outcome 是"可预测产出质量"的控制机制。客户端发送 `user.define_outcome` 事件定义验收标准，平台在执行中做 outcome 评估。

> ⚠️ 来源变更（2026-07 改版）：独立的 `outcomes.md` 文档页已从官网下线，但 outcome 概念**仍然存在**——已并入 Session/Event 数据结构与 [[deployment]] 的 `initial_events`。

## 定义 Outcome 事件

`user.define_outcome` 字段：

| 字段 | 必填 | 说明 |
|------|------|------|
| `description` | 是 | 期望结果描述 |
| `rubric` | 是 | 评判标准**对象**：`{"type":"text","content":"..."}` 或 `{"type":"file","file_id":"file_..."}` |
| `max_iterations` | 否 | 最大迭代次数 |
| `outcome_id` | — | 服务端返回的标识 |

```
POST /sessions/{id}/events
{"events":[{"type":"user.define_outcome",
  "description":"重构 refresh.ts 并补测",
  "rubric":{"type":"text","content":"1) 单测全过 2) 圈复杂度≤10 3) 无 lint 警告"}}]}
```

也可作为 [[deployment]] / [[forward-schedule]] 的 `initial_events` 每次运行注入（`initial_events` 允许的类型只有 `user.message`、`user.define_outcome`、`system.message`，1–50 个）。

[[forward-mode]] 同样支持：`api/forward/sessions/data-structure.md` 收录 `user.define_outcome`（字段 `description`、`rubric`、`outcome_id`、`max_iterations`）。

## 评估与观测

- Session 的 `outcome_evaluations` 数组承载评估结果（新 Session 为 `[]`）
- 事件流中的 span：`span.outcome_evaluation_start` / `_ongoing` / `_end`（见 [[event]]）——2026-08-15 版 `api/sessions/schemas.md` 仍收录这三个事件类型

> ⚠️ **[disputed] 2026-08-15**：旧结论「Webhook 白名单事件 `session.outcome_evaluation_started` / `_ended`」**已从官方文档移除** —— 2026-08-15 版 `webhooks.md` 只保留 14 个具名事件，其中没有任何 outcome 相关事件（见 [[webhook]]）。**处置建议**：Outcome 评估的观测请改用 SSE 事件流的 `span.outcome_evaluation_*`，或轮询 `GET /sessions/{id}` 读 `outcome_evaluations`；不要依赖 Webhook 感知评估进度。

> ⚠️ 另注：Forward Mode 的可用事件类型清单（`api/forward/sessions/data-structure.md`）**未收录** `span.outcome_evaluation_*`，只有 `span.model_request_end`。Forward 下能否观测评估 span 待确认。[inferred]

## Rubric 编写建议

- 编号列表、可测量（"≤200 字" 而非 "简洁"）
- 任务开始前或同时发送，让 Agent 一开始就知道目标
- 控制长度、拆分复杂验收项、避免条件相互矛盾（否则可能过度迭代）

## 交叉引用

- [[event]] — `user.define_outcome` 与 `span.outcome_evaluation_*`
- [[session]] — `outcome_evaluations` 字段
- [[deployment]] / [[forward-schedule]] — 定时任务注入 outcome
- [[forward-mode]] — Forward 下的 define_outcome 支持
- [[webhook]] — outcome 事件已从官方目录移除；[[production-checklist]]

## 来源

- raw/cloud-agents/api/sessions/schemas.md [official-docs] 2026-08-15 — `user.define_outcome` / `outcome_evaluations` / `span.outcome_evaluation_*`
- raw/cloud-agents/api/deployments/create.md [official-docs] 2026-08-15 — `initial_events`
- raw/cloud-agents/api/forward/sessions/data-structure.md [official-docs] 2026-08-15
- raw/cloud-agents/webhooks.md（具名事件目录已无 outcome 事件）[official-docs] 2026-08-15
- raw/_archive/cloud-agents/outcomes.md [official-docs] 2026-07-21 — 本页最初的依据；该页已随官网改版下线（实测 404），快照归档保留
