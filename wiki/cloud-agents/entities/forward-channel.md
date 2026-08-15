# Forward Channel（IM 渠道接入）

> [[forward-mode]] 的外部 IM 渠道：把钉钉 / 飞书 / 企业微信 / 个人微信的机器人连接绑定到 Identity + Template，让 IM 用户直接与 Agent 对话。

## 概述

Channel 解决「IM 消息如何进出 Agent」。它有两个正交维度：

| 维度 | 解决的问题 | 选项 |
|------|-----------|------|
| **渠道授权** | Forward 如何获得 IM 机器人的收发权限 | 扫码绑定（QR Session，**推荐**）或直连凭据 |
| **Identity 解析** | 某条上行消息用哪个 Identity + Template | `fixed` 或 `pairing` |

支持平台：`dingtalk`、`feishu`、`wecom`、`wechat`（个人微信仅支持扫码绑定）。`identity_resolution.mode` 创建后**不可修改**，切换须删除重建。

### 启停与绑定状态

- `enabled`（boolean，默认 `true`）是**人工启停开关**：创建时传 `false` 可先建后启；临时停止消息处理**优先用 Update Channel 设 `enabled=false`**，而不是删除重建。
- `binding_status`：`unbound` / `bound` / `expired`。
- **只有 `enabled=true` 且 `binding_status=bound` 时才会处理上行消息**——IM 侧无响应时先查这两个字段。
- `channel_config.response_options`：回复内容可见性配置。子字段 `include_tool_calls`（boolean，默认 `false`）与 `include_thinking`（boolean，默认 `false`）控制是否在 IM 回复中暴露工具调用与思考过程 [official-docs]。

## 渠道授权：扫码绑定（推荐）

### QR Session 生命周期与 API

**创建**：`POST /forward/channels/{channel_id}/qr_sessions`（可选 `Idempotency-Key`，无需请求体）。返回：

| 字段 | 说明 |
|------|------|
| `session_key` | 不透明短生命周期 key，用于轮询状态（非 Channel ID） |
| `qr_code_content` | 三方授权 URL 原始内容 |
| `qr_code_image_base64` | 服务端生成的二维码图片（`data:image/png;base64,...`） |
| `status` | 初始 `waiting` |
| `expires_at` | 过期时间（ISO 8601） |

**注意**：QR Session 是短生命周期的，超过 `expires_at` 后 `GET` 返回 404。不支持 QR Session 的渠道类型调用返回 400。Channel 已停用（`enabled=false`）时返回 409。

**轮询状态**：`GET /forward/qr_sessions/{session_key}`（路径前缀在 `/forward/qr_sessions/`，**不在** `/forward/channels/` 下）。

状态流转：`waiting`（等待扫码）→ `scanned`（已扫码）→ `confirmed`（已授权，`binding_status` 变为 `bound`） / `expired` / `denied` / `error`（`err_code`/`err_msg` 填充）。

完整流程：
1. `POST /forward/channels/{channel_id}/qr_sessions` → 得到 `qr_code_image_base64` + `session_key`
2. 展示二维码，用户用 IM 客户端扫码授权
3. 轮询 `GET /forward/qr_sessions/{session_key}` 直到 `confirmed`（或 `expired`/`denied`）
4. `confirmed` 后刷新 Channel 详情，`binding_status` 应为 `bound`

直连凭据（按需，无人值守场景）：钉钉 `client_id`+`client_secret`、飞书 `app_id`+`app_secret`、企微 `bot_id`+`secret`、个人微信无需凭据。凭据仅写入不回显。

## Identity 解析模式

- **fixed**（默认）：创建时固定 `identity_id`+`template_id`，所有上行消息用该上下文。适合单 Agent 服务多用户。
- **pairing**：Channel 仅代表 IM 传输连接；首次消息触发生成 6 位 Pairing Code，管理员调 `pair-channel`（`code`+`identity_id`+`template_id`）建立映射。Direct scope 以远端用户为边界，Room scope 以群/频道 ID 为边界。触发配对的原始消息不会重放，需重发。

### pair-channel（完成配对）

**`POST /forward/channel_pairings`**（请求体：`code`、`identity_id`、`template_id`；可选 `Idempotency-Key`）：

- 服务端用 PAT 解析出的 `user_id` + 规范化 `code` 定位待配对记录——**请求中无需传 `channel_id`**，响应中回填 `channel_id`
- 返回 Channel Pairing 对象：`id`（`pair_` 前缀）、`type:"channel_pairing"`、`channel_id`、`identity_id`、`template_id`、`status:"active"`、`paired_at`
- 幂等：相同 `code`+`identity_id`+`template_id` 重复提交返回已有 Pairing；任何字段不同返回 409
- 配对成功后 Forward 尽力向原始 IM 会话发送成功通知，通知失败**不回滚 Pairing**

### unpair-channel（解除配对）

**`DELETE /forward/channel_pairings/{pairing_id}`**：

- 响应 `{"id":"pair_xxx","deleted":true}`；即使 Pairing 已不存在，也返回 `deleted:true`（幂等）
- 解除后该会话范围内的下一条消息将触发新的 6 位 Pairing Code

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/forward/channels` | 创建 Channel |
| POST | `/forward/channels/{id}/qr_sessions` | 创建 QR Session（返回 `session_key`+二维码） |
| GET | `/forward/qr_sessions/{session_key}` | 轮询 QR Session 状态（注意：路径在 `/qr_sessions/` 下，非 Channel 子路径） |
| POST | `/forward/channel_pairings` | pairing 模式配对（传 `code`+`identity_id`+`template_id`，返回 `pair_` 对象） |
| DELETE | `/forward/channel_pairings/{pairing_id}` | 解除配对（幂等） |
| GET | `/forward/channels` · `/{id}` | 列出 / 获取 |
| POST | `/forward/channels/{id}` · DELETE `/{id}` | 更新 / 删除 |

### 列表查询

`GET /forward/channels` 查询参数：

| 参数 | 类型 | 说明 |
|------|------|------|
| `channel_type` | string | `wechat` / `wecom` / `feishu` / `dingtalk` |
| `enabled` | boolean | 按启停状态过滤 |
| `binding_status` | string | `unbound` / `bound` / `expired` |
| `identity_id` | string | 按 Identity 过滤 |
| `template_id` | string | 按 Template 过滤 |
| `limit` | integer | 默认 20，最大 100 |
| `after_id` / `before_id` | string | 游标分页（互斥） |

响应：`data[]` + `first_id` + `last_id` + `has_more`。`pairing` 模式的 Channel `identity_id` 和 `template_id` 均返回 `null`。

### 更新（可变字段集）

`POST /forward/channels/{channel_id}`，**merge-patch 语义**，未出现字段保持不变（可选 `Idempotency-Key`）。请求体只收 6 个字段：

| 字段 | 说明 |
|------|------|
| `name` | 展示名 |
| `identity_id` | **仅 `fixed` 模式**：换绑 Identity |
| `template_id` | **仅 `fixed` 模式**：换绑 Template |
| `enabled` | 人工启停开关 |
| `channel_config.credentials` | 更新渠道凭据，**用于凭据轮换**（仅写入不回显） |
| `channel_config.response_options` | 回复内容可见性（`include_tool_calls` / `include_thinking`） |

**锁死字段**：`id`、`type`、`channel_type` 不允许更新；`identity_resolution.mode` 创建后不可改（换模式只能删除重建）；`binding_status` 由系统维护，不能直接写。

三个容易踩的坑：

1. **`enabled=true` 只打开人工开关，不改变 `binding_status`。** 所以一个 `binding_status=expired` 的 Channel 即使重新置为 `enabled=true` 仍然不处理上行消息——必须重走 QR Session 重新授权。两个开关正交，不互相修复。
2. **`pairing` 模式不允许更新 `identity_id` / `template_id`**——这两者由 Pairing API 按消息范围绑定，改绑要走 `channel_pairings` 而不是 Channel update。
3. **`fixed` 模式改绑后已有会话关系可能停止复用**，新消息按新绑定创建会话。即改绑不会追溯已有对话，但也不保证旧对话能继续。

错误码上，**新**的 Template / Identity 不存在同样返回 404 `not_found_error`（与 Channel 本身不存在同码，靠文案区分）；新 Identity 已停用返回 409 `conflict_error`。

### 删除

`DELETE /forward/channels/{channel_id}` → `{"id":"channel_...","deleted":true}`。

- **硬删，不可恢复**；删后不再处理上行消息，也不能继续用于扫码绑定或发送渠道回复。官文直接给了替代方案：只是**临时**停止处理就用 update 设 `enabled=false`，不要删。
- Channel 是 Forward 里**硬删但不做引用检查**的资源（对比 Environment / Skill / Vault / File 删前会检查 Template 引用并可能 409）——没有“还在被引用”这类护栏，请自行确认。横向对照见 [[forward-mode]]。
- **删除不幂等**：Channel 不存在返回 404。这与同一页上的 unpair-channel（`DELETE /forward/channel_pairings/{id}`，即使已不存在也返 `deleted:true`）行为相反，重试逻辑不能两边共用。
- 独有 **502 `api_error`（Channel 删除失败）**：删除会触及第三方 IM 侧，失败时需重试并回读详情确认。

### 获取

`GET /forward/channels/{channel_id}` 返回完整 Channel 对象，与上文已记载的字段、启停/绑定约束一致，**无额外查询参数、无额外字段**。

## 常见错误码

| HTTP | type | 典型原因 |
|------|------|---------|
| 400 | `invalid_request_error` | 渠道类型不支持 / 解析模式与 `identity_id`+`template_id` 组合不匹配 / 缺少必要凭据 |
| 403 | `permission_error` | 渠道数量超出配额上限 |
| 404 | `not_found_error` | Template 或 Identity 不存在/不可见 |
| 409 | `conflict_error` | Identity 已停用 / 凭证校验冲突 |
| 502 | `api_error` | 渠道服务不可用 |

## 交叉引用

- [[forward-mode]] — 三级配置与 Identity / Template
- [[forward-schedule]] / [[forward-batch]] — Forward 的其他触发方式（定时 / 批量）
- [[qw-im-channel]] — QoderWork 的 IM 频道（跨产品对照）
- [[api-conventions]] — 认证与错误约定

## 来源

- raw/cloud-agents/api/forward/channels/message-channel-integration.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/channels/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/channels/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/channels/create-qr-session.md [official-docs] 2026-08-15（QR Session 创建路径、session_key、expires_at、支持渠道类型）
- raw/cloud-agents/api/forward/channels/get-qr-session.md [official-docs] 2026-08-15（轮询路径 /qr_sessions/{key}、状态枚举、err_code/err_msg）
- raw/cloud-agents/api/forward/channels/pair-channel.md [official-docs] 2026-08-15（pair_ 对象、PAT user_id+code 定位、幂等语义、通知失败不回滚）
- raw/cloud-agents/api/forward/channels/unpair-channel.md [official-docs] 2026-08-15（幂等 deleted:true、解除后触发新 Pairing Code）
- raw/cloud-agents/api/forward/channels/update.md [official-docs] 2026-08-15（merge-patch 可变 6 字段、锁死 id/type/channel_type/mode、enabled 不改 binding_status、pairing 不可改绑、fixed 改绑后会话可能停止复用、凭据轮换）
- raw/cloud-agents/api/forward/channels/delete.md [official-docs] 2026-08-15（硬删不可恢复、临时停用应用 enabled=false、404 不幂等、502 删除失败）
- raw/cloud-agents/api/forward/channels/get.md [official-docs] 2026-08-15（无额外字段；binding_status 由系统维护、enabled+bound 才处理上行、pairing 模式两个 ID 为 null 三条约束已在上文）
