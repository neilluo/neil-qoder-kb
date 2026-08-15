# API 约定（Conventions）

> Qoder Cloud Agents API 的通用约定：网关地址、认证、统一错误信封、游标分页、共享结构与 ID 前缀注册表。所有实体接口都遵循本页规则。

## 概述

Cloud Agents 全部 REST 接口共享的通用约定：网关与版本前缀、Bearer 认证、统一分页信封、统一错误信封与错误类型、资源 ID 前缀表、幂等与并发控制。任何单个接口页只描述自身字段，跨接口的共性都收在本页。

## 网关与版本

| 环境 | Base URL |
|------|----------|
| Global | `https://api.qoder.com/api/v1/cloud` |
| CN | `https://api.qoder.com.cn/api/v1/cloud` |

- 版本通过 URL 前缀 `/api/v1/cloud` 中的 `v1` 区分，无需版本头；当前处于 **Beta**。
- **Forward Mode** 接口位于独立前缀 `/api/v1/forward/*`（见 [[forward-mode]]）。
- **两套模式各自提供资源管理接口，平台不再设置独立的 Resources 层**；Forward 与 Managed 的资源接口相互独立，不可跨模式引用。Managed Mode 承载组织级 Environment / Skill / Vault / File / Memory Store / Model 资源接口。
- 单次请求 Body 上限 **4 MB**（超限截断 → 400 `invalid_request_error`）。
- 应用层暂无主动限流；网关有突发抑制/DDoS 防护，触发返回 429/503，建议对 5xx/429 指数退避（1s→2s→4s，≤3 次）。

### 通用请求头

| 头部 | 必选 | 说明 |
|------|------|------|
| `Authorization` | 是 | `Bearer <PAT 或 SAT>` |
| `Content-Type` | JSON 接口是 | `application/json`；multipart 接口（[[file]] 上传 / [[skill]] 上传）由客户端自动设置，勿手填 |
| `Idempotency-Key` | 否 | 幂等键，防重复创建（`POST /agents` 明确支持） |
| `x-qoder-beta` | 条件必选 | 使用 Beta 能力时必带。`tools` 含 `browser_toolset_20260714` 时必须包含 `browser-use-2026-07-14`，否则 400；能力不可用时 503 `feature_not_available` |

## 认证

授权头现接受**两类令牌**：`Authorization: Bearer <PAT 或 SAT>`。

| 类型 | 获取方式 | 适用场景 |
|------|------|------|
| **PAT**（个人访问令牌，前缀 `pt-`） | 控制台「设置 → API 令牌」创建，仅显示一次 | 开发、调试、个人脚本 |
| **SAT**（Service Account Token，短期） | 先创建 **SA API Key**，再通过 **Service Token Exchange** 接口置换出短期 SAT | 生产、服务间调用、定时调度 |

```
Authorization: Bearer $QODER_PAT
Content-Type: application/json   # 推荐但非强制
```

> 官方**不建议将 PAT 用于生产环境的调度任务**（PAT 绑个人 Credits 池，难归因，见 [[ca-billing]]），应走 SA → SAT 路径。

> ⚠️ **SAT 细节仍未文档化（2026-08-15 复核结论）**：`overview.md` 声称「Service Account 需先创建 SA API Key，再通过 Service Token Exchange 接口置换短期 SAT，**详见认证页**」，但被指向的 `api/conventions/authentication.md` 全文**只记载 PAT**（`pt-` 前缀、控制台「设置 → API 令牌」创建、仅显示一次）—— 官方文档自身存在悬空引用。因此 **Service Token Exchange 的端点、请求体、SAT 前缀与有效期至今无官方来源**，本页不作推断。
>
> 可确认的旁证：`api/skills/list.md`、`api/skills/create.md`、`api/forward/environments/create.md` 的请求头明确写 `Bearer <PAT 或 SAT>`，[[webhook]] 接口亦然 —— 说明 SAT **确实被网关接受**；其余接口页仍只写 `Bearer <PAT>`，属文档不一致而非能力差异 [inferred]。

详见 [[permission-model]]（工具级权限）与 [[vault]]（第三方凭据）。

## 统一错误信封

```json
{ "type": "error", "request_id": "cb80235f-...", "error": { "type": "<error_type>", "message": "...", "param": "<可选>" } }
```

| HTTP | error.type | 说明 |
|------|-----------|------|
| 400 | `invalid_request_error` | 参数无效/缺失、JSON 错误、超 4MB |
| 401 | ~~`authentication_error`~~ | **实测不成立** —— 401 不返本信封，见下节 |
| 403 | `permission_error` | 认证通过但无权访问目标资源 |
| 404 | `not_found_error` | 资源不存在 |
| 409 | `conflict_error` | 状态冲突（OCC 版本冲突、幂等键复用、终态操作） |
| 413 | `request_too_large_error` | 上传体超限（如 [[skill]] 包 > 50 MB） |
| 429 | `rate_limit_error` | 触发限流或配额限制（`POST /skills` 明确记载） |
| 500 | `api_error` | 服务端内部错误（建议退避重试） |
| 501 | `feature_not_available` | 已存在但未开放的能力（实测，见下） |
| 503 | `feature_not_available` | Beta 能力暂不可用（如 Browser Use） |

程序化处理应依据 `error.type` 而非 HTTP 码；记录 `request_id` 便于排查。

### ❗ 401 不走上述信封（实测推翻官方文档）

`api/conventions/errors.md` 声称 401 返回 `{"error":{"type":"authentication_error","message":"Invalid API key or token."}}`，
并给了复现命令 `curl .../cloud/agents -H "Authorization: Bearer pt-invalid-token"`。
**原样跑该命令，实际得到的是一个形状完全不同的信封**：

```json
{ "code": "TOKEN_INVALID", "message": "invalid pt-token", "timestamp": "1786780984885" }
```

无 `error` 包裹、无 `type`、无 `request_id`，**`authentication_error` 这个值从未出现过**。
它来自上游网关而非 Cloud Agents 本体，三种 `message` 分别对应三种原因：

| 场景 | HTTP | `message` |
|------|------|-----------|
| PAT 形状对但无效/已失效 | 401 | `invalid pt-token` |
| 未带 `Authorization` 头（包括只给 `x-api-key`） | 401 | `missing authorization token` |
| 路径未被路由到 Cloud Agents（见下节） | 401 | `invalid apikey` |

**工程后果**：任何 `resp.error.type === 'authentication_error'` 式的错误处理会在 401 上
抛空指针。鉴别方法：**顶层有 `code` 字段就是网关错误，有 `error` 对象才是业务错误**。

### ❗ `/api/v1/*` 是兼容一切的网关，不存在的路径不返 404

实测：`POST /api/v1/zzz`、`/api/v1/a/b/c/d/e` 这类**编造路径同样返 401 `invalid apikey`**，
而不是 404。只有 `/api/v1/cloud/*` 与 `/api/v1/forward/*` 会被路由到 Cloud Agents；
这两个前缀下的未知子路径才返**纯文本** `404 page not found`（非 JSON）。

由此得到一个实用的**端点存在性探测判别器**（仅在这两个命名空间内有效）：

| 响应 | 含义 |
|------|------|
| 纯文本 `404 page not found` | 路由未注册，端点不存在 |
| JSON `{"error":{...}}` | 路由存在，仅参数/权限/状态被拒 |
| JSON `{"code":"TOKEN_INVALID",...}` | **没走到 Cloud Agents**，不能据此推断端点存不存在 |

最后一行是个真实陷坑：拿 401 当“端点存在”的证据会把**任意编造路径**都认成存在。

### ❗ 501 `feature_not_available`：已注册但未开放的端点

文档只把 `feature_not_available` 挂在 503（Beta 能力），实测存在**501** 的用法，
且信封多了两个文档未提的字段：

```json
{ "error": { "type": "feature_not_available", "feature": "vault_update",
             "available_from": "a future release",
             "message": "Feature 'vault_update' is not available until a future release." },
  "request_id": "...", "type": "error" }
```

触发方式：`POST /cloud/vaults/{id}` —— **这是一个文档完全未收录的已注册端点**
（`raw/cloud-agents/api/vaults/` 下无 update 页）。`PATCH` 同路径返 405，可见只有 POST 被路由。
`POST /forward/vaults/{id}` 同样返 501 `vault_update`，但**不带** `feature`/`available_from` 两字段。

连带澄清了一个误判：`raw/cloud-agents/api/forward/vaults/delete.md` 错误码表里那条
501「当前尚未开放的 Vault 字段更新能力」**不是复粘残留也不是文档 bug**，
而是实存的错误形态（Vault 资源簇共用同一张错误表）。

### 错误信封里的 `code` 字段（文档未列）

部分业务错误在 `error` 对象内额外带 `code`，比 `type` 粒度更细：

```json
{ "error": { "code": "template_not_found", "message": "template not found",
             "type": "not_found_error" }, "request_id": "...", "type": "error" }
```

同一 `type` 下用 `code` 区分具体原因；但 `code` **不是每条错误都有**，读取时必须容错。

两个反直觉映射，集成时务必处理：

1. **ID 前缀写错会得到 404 而不是 400**。`POST /sessions` 传缺 `agent_` 前缀的 `agent`、或缺 `env_` 前缀的 `environment_id`，一律解析为 404 `not_found_error`。
2. **409 不一定配 `conflict_error`**。`POST /sessions` 在「引用文件未 ready」「资源路径/ID 冲突」时返回 **409 + `invalid_request_error`**，与 OCC 的 409 + `conflict_error` 并存（见 [[occ-versioning]]）。别用 HTTP 409 反推 `error.type`。

   同一 HTTP 码两种 `error.type` 的确证样本（都来自移除类操作）：`DELETE /environments/{id}` 在被引用时是 **409 + `invalid_request_error`**，而 `POST /deployments/{id}/archive` 对已归档对象是 **409 + `conflict_error`**。

## 游标分页

### 请求参数

| 参数 | 类型 | 必需 | 默认 | 说明 |
|------|------|------|------|------|
| `limit` | integer | 否 | **20** | 每页数量，**范围 1–100** |
| `page` | string | 否 | — | 上次响应 `next_page` 原样回传的不透明游标 |
| `after_id` | string | 否 | — | 兼容游标：返回该 ID 之后的记录 |
| `before_id` | string | 否 | — | 兼容游标：返回该 ID 之前的记录（用于**向前**翻页） |

`page`/`before_id`/`after_id` **三者互斥**，同传多个 → 400 `invalid_request_error`（实测确认，错误文案 `Only one of 'page', 'before_id' or 'after_id' may be provided.`）。`page` 语义等价于 `after_id`（[[file]]、[[vault]] 列表页明确称其为「Claude 风格的向后翻页游标」）。

> ⚠️ **上述互斥校验只在 Managed 侧生效**（[verified-by-api] 2026-08-15）：
> `GET /cloud/agents?page=a&after_id=b` 返 **400**，而同样组合打
> `GET /forward/templates?page=a&after_id=b` 返 **200** —— Forward 侧根本没跑这条校验。
> 传入不存在的游标在**两侧都是 200 空结果**（不是 404 也不是 400）。

`limit` 边界与确切错误消息：

| 传值 | 行为 |
|------|------|
| 不传 | 返回 20 条 |
| 1 / 100 | 最小 / 最大合法值 |
| 0 或负数 | 400，`Field 'limit' must be a positive integer.` |
| > 100 | 400，`limit exceeds maximum of 100` |

### 响应信封

```json
{ "data": [...], "next_page": "agent_def456", "first_id": "agent_abc123", "last_id": "agent_def456", "has_more": true }
```

- `next_page`（string|null）：**并非完全不透明** —— [[agent]]/[[environment]]/[[deployment]]/Work 四个列表页均明确记载「`has_more` 为 true 时 `next_page` 等于 `last_id`，否则为 `null`」。仍建议按响应原样回传，不要自行拼造。
- 空结果 / 末页：`data: []`、`next_page`/`first_id`/`last_id` 全为 `null`、`has_more: false`。
- 游标在数据变动时保持稳定，可在多客户端间并行分页。

#### ❗ 实测：存在四种不同的列表信封，不是一种

[verified-by-api] 2026-08-15。本页上述信封只对 Managed 侧成立：

| 信封形态 | 顶层键 | 适用范围 |
|---------|-------|---------|
| A（文档描述的） | `data` `first_id` `last_id` `has_more` **`next_page`** | `/cloud/*` 各列表 |
| B | `data` `first_id` `last_id` `has_more`（**无 `next_page`**） | `/forward/{templates,identities,channels,sessions}` |
| C | `data` `has_more` **`object`**（无 `first_id`/`last_id`） | `/forward/batches` |
| D | **仅 `data`**（无任何分页字段） | `/cloud/webhook_events` |

**工程后果**：把分页封装写成“读 `next_page` 直到为空”，在 Forward 侧会**第一页就停**
（`next_page` 永远 `undefined`），在 `/forward/batches` 与 `webhook_events` 上还会因缺
`last_id` 而无法退回 `after_id` 方案。跨两侧的通用写法是只依赖 `has_more` + `last_id`。

既有结论保留并收敛：[[forward-mode]] 曾标 `[disputed]`「本页记载 `page`/`next_page`，
但 Forward 实际用 `after_id`/`before_id`」—— 实测确认后端差异真存在，**不再是矛盾而是事实**。

### 排序方向（有例外）

默认按创建时间/资源 ID **降序**（最新在前）。例外：

- [[self-hosted-environment]] 的 `GET /environments/{id}/work` 按 ID **升序**返回，等同队列创建顺序。
- [[session]] 列表额外支持 `order=asc|desc`（默认 `desc`）显式指定。

### 通用列表过滤器

各资源列表接口大量复用同一组过滤参数（并非每个接口全支持，以各实体页为准）：

| 参数 | 支持的资源 | 说明 |
|------|-----------|------|
| `include_archived` | Agent / Environment / Session / Memory Store / Vault / Deployment / Dream | 默认 `false`，归档资源不出现在默认列表 |
| `created_at[gte]` / `[lte]` | Agent / Environment / Memory Store / Deployment | RFC 3339；格式错误 → 400 |
| `created_at[gt]` / `[lt]` | Session（另有 `gte`/`lte`） | 严格大于 / 小于 |
| `name`（前缀、不区分大小写） | File（`name`）/ Memory Store / Vault / Skill（`display_title`） | 前缀搜索，非全文检索 |
| `status` / `statuses` | Deployment（`active`/`paused`）/ Session（`running`/`idle`/`rescheduling`/`terminated`） | 归档状态不在此枚举内，用 `include_archived` |

## 归档（软删）与删除（硬删）

两类移除语义在 Managed 核心资源上**并不统一**，是集成时最容易踩的一类差异。先记通用规则：

- **archive = 软删**：`POST /{资源}/{id}/archive`，无请求体，返回 **200 + 完整资源对象**，`archived_at` 被填充、`updated_at` 刷新为归档时刻。对象**仍可按 ID `GET`**，只是从默认列表消失（列表须传 `include_archived=true` 才出现）。
- **delete = 硬删**：`DELETE /{资源}/{id}`，返回 **200 + 墓碑体** `{"id":"...","type":"<资源>_deleted"}` —— **不是**完整对象、**不是** 204。删除后按 ID 再取应为 404 [inferred]（各 delete 页只记载「返回删除确认」，未显式描述后续 GET 行为）。
- **没有任何资源提供 unarchive / 取消归档端点**；[[deployment]] 归档页更明确写「通过 API 不可逆」。归档是单向操作，**软删并不等于可恢复**。
- `archived_at` 是判定归档的**唯一**依据。[[session]] 归档后 `status` **不会**变成 `"archived"`（仍是 `idle` 等）；[[deployment]] 归档后 `status` 仍为 `"active"`。用 `status` 判归档必错。

### 跨资源对照表（Managed 核心资源）

| 资源 | 硬删 `DELETE` | 软删 `archive` | 重复归档 | 归档前置状态 | 存在依赖时 |
|------|--------------|---------------|---------|------------|-----------|
| [[agent]] | **无此端点** | ✓ `POST /agents/{id}/archive` | **幂等 200** | 无要求 | 未记载（错误表仅 401/403/404） |
| [[session]] | ✓ → `session_deleted` | ✓ `POST /sessions/{id}/archive` | 未记载 [inferred] 幂等 | 无要求 | 未记载 |
| [[environment]] | ✓ → `environment_deleted` | ✓ `POST /environments/{id}/archive` | **幂等 200** | 无要求 | **DELETE → 409**，官方文案直接要求改用归档 |
| [[deployment]] | **无此端点** | ✓ `POST /deployments/{id}/archive` | **409 `conflict_error`** | 无要求 | 未记载 |
| [[dream]] | **无此端点** | ✓ `POST /dreams/{id}/archive` | **幂等 200** | **仅终态**（`completed`/`failed`/`canceled`） | `pending`/`running` → 400，须先 cancel |

> 本表只覆盖上述五个核心资源。[[memory-store]] / [[vault]] / [[skill]] / [[file]] 以及 Forward 侧资源（[[forward-mode]]）的移除语义另有差异（Forward Template 甚至 `DELETE` 直接 405），以各自实体页为准。

### 三条可直接写进代码的结论

1. **重复归档不能统一当幂等处理**。Agent / Environment / Dream 重复归档返 200，**Deployment 返 409 `conflict_error`**。重试逻辑若把归档当幂等操作无脑重发，只有 Deployment 会炸 —— 对它须把 409 当成「已达期望状态」吞掉。
2. **没有级联删除，也没有静默**。平台的一致选择是「**阻断新引用 + 保留既有引用**」：
   - `DELETE /environments/{id}` 在仍被 Session 或 tool call 引用时返回 **409 `invalid_request_error`**，消息形如 `Environment 'env_...' is in use and cannot be deleted: 1 session still reference it. Archive the environment instead.` —— 既不级联删 Session，也不静默成功。
   - Environment 归档后**不能再用于创建新 Session**，但**已关联的 Session 不受影响**。
   - `POST /deployments/{id}` 把 `agent` 或 `environment_id` 指向**已归档**的对象 → **400 `invalid_request_error`**。即归档对象对「新建引用」是不可用的，对「已存在引用」是透明的。
   - 归档 Agent 时其在跑 Session 会怎样**官方未记载**：Agent 归档端点错误表只有 401/403/404（无 409），且 Session 持有 Agent 的版本快照，故推断在跑 Session 不受影响、归档也不被阻断 [inferred]。
3. **只有 archive 没有 delete 的三个资源都带「历史/溯源」属性**：Agent 有版本快照且被 Session / Deployment 引用，Deployment 有 Run 历史，Dream 有 `usage` 与 `outputs`。官方未解释设计意图，但 Environment 的 409 文案（`Archive the environment instead.`）说明平台倾向以归档保全引用完整性 [inferred]。

## 共享结构

- **Metadata**：扁平字符串键值，≤16 key（key≤64 / value≤512 Unicode 字符），默认 `{}`。
- **时间戳**：UTC 的 ISO 8601 / RFC 3339 字符串。

### `metadata` patch 语义（有一处跨资源不一致）

所有 `update` 端点对 `metadata` 都是 **merge-patch**：对象内 `key: "值"` 为 upsert，`key: null` 为**删除该 key**，未提及的 key 保持不变。但**顶层传 `metadata: null` 两个资源语义相反**：

| 资源 | 顶层 `"metadata": null` |
|------|------------------------|
| [[deployment]] | **清空全部 metadata** |
| [[session]] | **no-op**（无任何效果） |

想清空 metadata 又要跨资源通用，应显式把每个已存在的 key 传成 `null`，别依赖顶层 `null`。

## ID 前缀注册表

| 资源 | 前缀 | 资源 | 前缀 |
|------|------|------|------|
| Agent | `agent_` | Memory store | `memstore_` |
| Environment | `env_` | Memory entry | `mem_` |
| Session | `sess_` | Memory version | `memver_` |
| Session event | `evt_` | Work item | `work_` |
| Session thread | `sthr_` | Dream | `drm_` |
| Turn | `turn_` | Deployment | `dep_` |
| File | `file_` | Deployment run | `drun_` |
| Vault | `vault_` | Forward template | `tmpl_` |
| Vault credential | `vcred_` | Forward identity | `idn_` |
| Skill | `skill_` | Forward identity config | `cfg_` |
| Model | （无前缀，如 `ultimate`） | Forward channel / QR | `channel_` / `qr_` |
| Webhook event / secret | `whevt_` / `whsec_` | Forward schedule / run | `sched_` / `srun_` |
| — | — | Forward resource | 复用被注册资源自身的前缀 |

> 注 1：`sthr_` 与部分早期文档中的 `sthread_` 指同一 Session Thread 概念，以 conventions schema 的 `sthr_` 为准。
>
> 注 2：官方 `conventions/schemas.md` 的前缀表**不含** Dream(`drm_`)、Deployment(`dep_`)、Deployment run(`drun_`)、Webhook(`whevt_`/`whsec_`) 四组 —— 它们来自各自的资源文档页，本表已合并，比官方单页更全。

## 交叉引用

- [[occ-versioning]] — 409 冲突背后的乐观并发控制
- [[permission-model]] — 工具调用权限；[[vault]] — 凭据托管
- [[sse-event-stream]] — 事件流与 `Last-Event-ID` 重连（注意 2026-08-24 初始连接行为变更）
- [[ca-billing]] — Credits 计费与 PAT 用于生产的风险
- [[forward-mode]] — Forward 独立网关前缀

## 来源

- raw/cloud-agents/api/conventions/overview.md [official-docs] 2026-08-15
- raw/cloud-agents/api/conventions/authentication.md（PAT 获取/Bearer 格式；**未记载 SAT**）[official-docs] 2026-08-15
- raw/cloud-agents/api/conventions/errors.md [official-docs] 2026-08-15
- raw/cloud-agents/api/conventions/pagination.md（limit 边界与错误消息、游标互斥、空结果信封）[official-docs] 2026-08-15
- raw/cloud-agents/api/conventions/schemas.md（Metadata 限制、错误信封、ID 前缀表）[official-docs] 2026-08-15
- raw/cloud-agents/api/overview.md（Forward/Managed 双模式、无独立 Resources 层）[official-docs] 2026-08-15
- raw/cloud-agents/overview.md（SAT / Service Token Exchange 仅此页提及）[official-docs] 2026-08-15
- raw/cloud-agents/api/agents/create.md（`Idempotency-Key`、`x-qoder-beta`、503 `feature_not_available`）[official-docs] 2026-08-15
- raw/cloud-agents/api/agents/list.md、raw/cloud-agents/api/environments/list.md、raw/cloud-agents/api/deployments/list.md（`next_page` = `last_id` 语义、`include_archived`、`created_at[gte|lte]`）[official-docs] 2026-08-15
- raw/cloud-agents/api/files/list.md、raw/cloud-agents/api/vaults/list.md（`page` ≡ `after_id`「Claude 风格」）[official-docs] 2026-08-15
- raw/cloud-agents/api/skills/create.md（429 `rate_limit_error`）、raw/cloud-agents/api/sessions/create.md（前缀错误 → 404、409 + `invalid_request_error`）[official-docs] 2026-08-15
- raw/cloud-agents/api/agents/archive.md（归档幂等 200、归档后仍可按 ID GET、不递增 version）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/archive.md（`archived_at` 填充但 `status` 不变为 archived）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/delete.md（墓碑体 `session_deleted`）[official-docs] 2026-08-15
- raw/cloud-agents/api/environments/archive.md（归档幂等、归档后不可创建新 Session、已关联 Session 不受影响）[official-docs] 2026-08-15
- raw/cloud-agents/api/environments/delete.md（被引用时 409 + `invalid_request_error` 及其确切文案、墓碑体 `environment_deleted`）[official-docs] 2026-08-15
- raw/cloud-agents/api/deployments/archive.md（**重复归档 409 `conflict_error`**、官方明示不可逆、无 unarchive 端点）[official-docs] 2026-08-15
- raw/cloud-agents/api/deployments/update.md（顶层 `metadata:null` 清空全部、引用已归档 Agent/Environment → 400）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/update.md（顶层 `metadata:null` 为 no-op）[official-docs] 2026-08-15
- raw/cloud-agents/api/dreams/archive.md（仅终态可归档、幂等、pending/running → 400）[official-docs] 2026-08-15
- [verified-by-api] 2026-07-21：分页信封（data/first_id/last_id/has_more/next_page）、错误信封（type/request_id/error.type，404=not_found_error）、Bearer 认证均实测吻合
