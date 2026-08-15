# Webhook（生命周期事件订阅）

> 通过 HTTP Webhook 订阅 Cloud Agents 的生命周期事件——端点管理 API、投递与 HMAC 签名校验，以及完整事件目录。无需轮询即可实时获知 [[session]] / [[agent]] 等资源的状态变更。

## 概述

Webhook 是事件驱动的推送机制：当资源发生生命周期变化时，平台以 HTTP `POST` 把结构化事件推送到你注册的 URL。

- **投递语义**：at-least-once（需按事件 `id` 幂等去重，重试时 `id` 不变）
- **信封结构**：`{ id, created_at, type:"event", data:{ id, type, ... } }`
- **安全**：`signing_secret`（`whsec_`）+ 指数退避重试
- **ID 前缀**：事件 **`whe_`**、签名密钥 `whsec_`（端点 ID 为 UUID）

> ⚠️ **2026-08-15 修正**：事件 ID 前缀为 `whe_`（旧结论 `whevt_` 失效，以 webhooks.md 信封示例为准）。认证支持 PAT 或 SAT（见 [[api-conventions]]）。

## 端点管理 API

Base URL：`https://api.qoder.com/api/v1/cloud`（CN：`https://api.qoder.com.cn/api/v1/cloud`）。

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/webhook_endpoints` | 创建端点（**201**；`signing_secret` 仅此一次返回） |
| GET | `/webhook_endpoints` · `/{id}` | 列出 / 获取 |
| PUT | `/webhook_endpoints/{id}` | 更新 url/description/events |
| DELETE | `/webhook_endpoints/{id}` | 删除（204，未投递事件丢弃） |
| POST | `/webhook_endpoints/{id}/test` | 发送测试事件（202） |
| POST | `/webhook_endpoints/{id}/enable` · `/disable` | 启用 / 禁用 |
| GET | `/webhook_events` · `/{id}` | 投递记录审计 |

端点对象字段：`id`、`url`（必须是公网 **HTTPS 443** URL）、`description`、`events[]`、`active`、`signing_secret`（`whsec_`，仅创建返回）、`consecutive_fail`、`last_success_at`、`last_failure_at`（无失败记录为 `null`）、`created_at`、`updated_at`。

> `signing_secret_version` 已不在官方字段表中（旧结论保留待复核）。测试事件响应返回 `{event_id, delivery_rows}`。

## 投递与签名校验

官方文档当前只声明两个投递请求头：`Content-Type: application/json`、`User-Agent: QoderCloudAgents-Webhook/1.0`。

> ⚠️ **[disputed] 2026-08-15**：2026-08-15 版 `webhooks.md` **整节删除了 HMAC 签名说明**（全文已无 `Webhook-Signature` / HMAC / 签名算法描述），但仍保留 `signing_secret`（`whsec_`）且强调「仅创建时返回一次，请安全保存」。因此无法判定是签名能力下线还是文档缺失。**处置建议**：继续按下述算法校验（收到签名头就验、缺失则回退到「按事件 `id` 幂等 + 反查 `GET /webhook_events/{id}` 核对」），不要因文档缺失而移除校验代码。以下为 2026-07-21 记录的旧结论（保留）：

> ✅ **[verified-by-api] 2026-08-15 —— 上述 `[disputed]` 部分收敛：签名基础设施是活的，不是残留**
>
> | 实测项 | 结果 |
> |--------|------|
> | `POST /cloud/webhook_endpoints` 是否仍发 secret | ✅ 返 **201** + `signing_secret: "whsec_..."` |
> | “仅创建时返回一次”是否真实 | ✅ `GET /cloud/webhook_endpoints/{id}` **不包含** `signing_secret` |
> | 新发现（文档未提） | `signing_secret_version: 1` —— 密钥**有版本号** |
> | 新发现（文档未提） | `consecutive_fail: 0` —— 服务端**在跟踪连续投递失败数** |
> | 是否有密钥轮换端点 | ❌ `rotate_secret` / `rotate` / `secret/rotate` 等均不存在（纯文本 404） |
> | 是否有投递记录端点 | ❌ `webhook_deliveries` / `{id}/deliveries` / `{id}/attempts` 均不存在 |
>
> **结论**：`signing_secret` 带版本号、只在创建时下发、且服务端同时在统计投递失败数
> —— 这三件事共同说明投递与签名链路是**活跃且受监控**的，不是废弃残留字段。
> 因此「文档删了签名说明」最合理的解释是**文档回退**，而非能力下线。
>
> **仍未验证的部分（保留 `[disputed]`）**：具体的请求头名（`Webhook-Signature`）
> 与 HMAC 算法无法在本环境证实 —— 服务端既无投递记录端点（无法从内部回看请求头），
> 而外部接收端（webhook.site）**被企业网络安全策略拦截**。要给出定论需在一个能公网
> 回显请求头的环境重测。处置建议不变：收到签名头就验，缺失则回退到幂等 + 反查。
>
> 另两个实测到的投递行为陷坑：
> 1. **`POST /webhook_endpoints/{id}/test` 返 202 并不代表真的投递了**。响应体是
>    `{"event_id":<int>,"delivery_rows":<int>}`；若该端点**未订阅 `webhook.test`**，
>    得到的是 `delivery_rows: 0`（静默零投递）；订阅后才是 `delivery_rows: 1`。
> 2. **时间戳序列化不一致**：Webhook 子系的 `created_at`/`updated_at` 用本地偏移
>    （`2026-08-15T16:05:03.4333+08:00`），而全库其它资源用 UTC `Z`；同一个事件对象内
>    `payload.emitted_at` 又是 UTC `Z` —— 单对象内混用两种格式，解析器必须两者都吃。

投递请求头（旧）：额外含 `Webhook-Signature: t=<unix>,v1=<hmac_hex>`。

**签名算法**：`signature = HMAC_SHA256(signing_secret, "<t>.<raw_body>")`。校验 步骤：
1. 从 `Webhook-Signature` 取 `t` 与 `v1`；
2. 校验 `t` 在容忍窗口内（建议 **600 秒**）防重放；
3. 用 `signing_secret` 对 `"<t>.<raw_body>"`（原始字节）算 HMAC-SHA256；
4. 与 `v1` 做**恒时比较**（timing-safe）。

**重试策略**：共 4 次尝试——立即 / +1s / +5s / +30s，全部失败进入死信队列。`2xx`=成功；`4xx`=不重试并标记丢弃；`5xx`/超时（默认 30s）=重试。`consecutive_fail` > **20** 触发降级告警。

## 事件目录（2026-08-15 重构）

信封 `data` 含 `id`（资源 ID）+ `type`（事件类型）；Thread 事件额外带 `session_thread_id`，Agent 事件额外带 `version`。**`events` 只能填下表中的具名事件**。

| 事件类型 | `data` 额外字段 | 触发条件 |
|---------|---------------|---------|
| `session.updated` | — | Session 元数据被修改 |
| `session.deleted` | — | Session 被永久删除 |
| `session.status_run_started` | — | Agent 开始一轮运行 |
| `session.status_idled` | — | Turn 执行完成，回到 idle |
| `session.thread_created` / `thread_idled` / `thread_terminated` | `session_thread_id` | Thread 创建 / 进入 idle / 被终止 |
| `agent.created` / `updated` / `archived` / `deleted` | `version` | Agent 生命周期 |
| `deployment_run.started` / `succeeded` / `failed` | — | **新增已实现**：一次 [[deployment]] Run 开始 / 成功 / 失败 |

### 相对 2026-07-21 的差异

| 变化 | 说明 |
|------|------|
| ✅ 新增可用 | `deployment_run.started`/`succeeded`/`failed` 由「规划中」转为**有真实发送链路** |
| ⚠️ 目录收窄 | `session.created`、`session.archived` **不在**当前具名事件表中；原「白名单已注册但无触发点」的 `session.pending`/`running`/`idled`/`requires_action`/`status_run_failed`/`status_terminated`/`status_rescheduled`/`status_paused_*`/`outcome_evaluation_*`、`vault.*`、`vault_credential.*` 全部**从文档移除** |
| ⚠️ 通配符 | `events: ["*"]` 与 `webhook.test` **不再出现在官方文档**，只说明「只能使用表中具名事件」 |

> ⚠️ **[disputed]**：上述被移除项在 2026-07-21 曾被记录为「可订阅」。无法确认是能力下线还是文档收敛为「仅列已实现」。**新集成只订阅上表事件**；已订阅被移除事件的端点应主动核对 `GET /webhook_endpoints/{id}` 回显的 `events`，并改用 [[sse-event-stream]] 或轮询兜底。`session.status_idled`（Webhook）与 `session.status_idle`（SSE 事件流）是两套不同命名，勿混用。

> ✅ **[verified-by-api] 2026-08-15 —— 上述 `[disputed]` 已定案：是「文档收敛为子集」，不是能力下线**
>
> 判定方法（关键在于先立对照组）：服务端 **确实在校验事件名** ——
> 传 `totally.bogus.event.xyz` 返 **400 `Unknown event type: ...`**，传 `events: []` 返
> **400 `Field 'events' is required.`**。既然校验生效，那么“能创建成功”就是
> “该事件类型仍在服务端注册表里”的正向证据。
>
> 结果：**全部被 2026-08-15 文档删除的事件仍可订阅（均返 201）**：
> `session.outcome_evaluation_started` / `session.outcome_evaluation_ended` /
> `vault.created` / `vault.updated` / `vault.deleted` /
> `vault_credential.created` / `vault_credential.deleted`
>
> 双向校验：下述事件名则确实**未注册**（均返 400），说明它不是“什么都收”：
> `memory_store.*` / `skill.*` / `environment.*` / `file.created` / `dream.*` /
> `deployment.created` / `deployment_run.skipped` / `forward_session.created` /
> `session.status_rescheduling` / `session.status_canceling` / `session.thread_started`
>
> **另有 9 个官方文档未列但实际可订阅的事件**（文档的 14 个具名事件只是子集）：
>
> | 事件 | 价值 |
> |------|------|
> | `session.created` | Session 创建（文档只有 `session.updated`/`deleted`） |
> | `session.archived` | 弥补归档无法从 `status` 判断的问题 |
> | `session.status_run_failed` | **文档只有 `run_started`，失败态竟未列** |
> | `session.status_terminated` | 终止态 |
> | `webhook.test` | 必须订阅它，`/test` 才会真的投递（见上节） |
> | 以及上述 7 个被删除但仍注册的 vault/outcome 事件 | — |
>
> **工程后果**：要监控失败就必须订阅 `session.status_run_failed`，而它不在官方目录里
> —— 只按文档那 14 个事件接入会**永远收不到运行失败通知**。
> 反之，已订阅 `vault.*` / outcome 类事件的端点**不必急于下线**（仍可订阅），
> 但因已退出官方目录，属于无兼容性承诺的表面区，不宜作为新集成的唯一信道。
>
> 修正上表一处：`webhook.test` 并非「不再出现」于能力层，它**仍是可订阅事件**；
> 真正无法使用的是通配符 `events: ["*"]`（本轮未单独测试通配符）。

## 交叉引用

- [[event]] — Session 内的实时事件对象（与 Webhook 事件目录呼应）
- [[sse-event-stream]] — SSE 实时流（拉模型）vs Webhook（推模型）
- [[session]] / [[agent]] — 主要事件来源
- [[deployment]] / [[vault]] — `deployment.*` / `vault.*` 事件资源
- [[api-conventions]] — 错误信封（`error.type` + `request_id`）

## 来源

- [verified-by-api] 2026-08-15：`POST /cloud/webhook_endpoints` 返 **201**，仍下发 `signing_secret`（`whsec_`）；`GET /{id}` 不回 secret（证实”仅创建时返回一次“）；发现文档未提的 `signing_secret_version` 与 `consecutive_fail`；无密钥轮换端点、无投递记录端点；`DELETE /{id}` 返 **204**；`POST /{id}/test` 返 **202** `{event_id,delivery_rows}`，未订阅 `webhook.test` 时 `delivery_rows=0`；`GET /cloud/webhook_events` 信封**仅有 `data`**且事件 `id` 是**整型**（非前缀字符串），记录含 `idempotency_key`（形如 `webhook.test:<endpoint_id>:<ts>`）但**不含任何投递结果/请求头字段**；事件名受严格校验（编造名 → 400 `Unknown event type`，`events: []` → 400），据此确认被文档删除的 7 个 vault/outcome 事件**仍可订阅**，并发现 9 个未文档化事件（含 `session.status_run_failed`）
- 局限：投递请求头（`Webhook-Signature`）与 HMAC 算法**本轮无法验证** —— 无投递记录端点，且外部回显服务（webhook.site）被企业网络策略拦截

- raw/cloud-agents/webhooks.md [official-docs] 2026-08-15
- raw/cloud-agents/webhooks.md [official-docs] 2026-07-21（HMAC 签名算法、通配符 `*`、白名单事件——现已从官方文档移除，保留供旧集成参考）
