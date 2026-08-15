# Vault（凭据托管）

> 安全托管第三方凭据并注入到 [[session]]：把 GitHub / Jira / 数据库 / 自建 MCP server 的 Token 交平台保管，运行时按需注入，无需硬编码。

## 概述

层级：**Vault → Credential**。ID 前缀：Vault `vault_`、Credential `vcred_`。密文只写不回显，服务端加密存储，仅关联的 Session 运行时可访问。

## 对象结构

**Vault**：`id`、`type:"vault"`、`display_name`（≤255）、`credentials`（仅创建响应返回，值为空数组；凭证走独立接口管理）、`metadata`、`archived_at`（active 时 `null`）、时间戳。

**Credential**：`id`(`vcred_`)、`type:"vault_credential"`、`vault_id`、`auth`（ 脱敏，不含密文）、`display_name`（**兼容字段：当前响应固定为 `null` 且不持久化**，创建时可传但不要依赖）、`metadata`（省略时 `{}`）、`archived_at`、时间戳。

## 凭证鉴权类型（auth.type）

| type | 关键字段 | 用途 |
|------|---------|------|
| `static_bearer` | `mcp_server_url` + `token`（只写） | Bearer Token 连 MCP server |
| `mcp_oauth` | `mcp_server_url`（≤2048）+ `access_token`（只写）+ `expires_at`（RFC 3339）+ `refresh`（响应去除 `refresh_token` 与 `client_secret`） | OAuth（如 [[cloud-use]] 的阿里云 MCP） |
| `environment_variable` | `secret_name`（匹配 `[A-Za-z_][A-Za-z0-9_]*`）+ `secret_value`（只写） | 以环境变量注入 |

密文（`token`/`access_token`/`refresh_token`/`client_secret`/`secret_value`）永不在响应中返回。

### 密文不回显的确切表现

不是 `null`，也不是 `"sk-***"` 这类遮罩串——**整个键在响应 JSON 里直接缺席**。以 `static_bearer` 为例：

```json
// 请求体的 auth
{ "type": "static_bearer", "mcp_server_url": "https://example.com/mcp", "token": "your-access-token" }

// 响应的 auth——token 键整个消失，而不是 "token": null 或 "token": "***"
{ "type": "static_bearer", "mcp_server_url": "https://example.com/mcp" }
```

- 三类 `auth` 统一行为：非密文字段（`type`、`mcp_server_url`、`secret_name`、`expires_at`）原样回显，密文键整个省去。
- `mcp_oauth` 的 `refresh` 对象**本体保留**，但其内部的 `refresh_token` 与 `client_secret` 两个键被去除。
- 四个接口（create / get / list / archive credential）**全部**适用此规则；官方措辞是密文「只在创建请求中接收，永远不会在响应中返回」。
- 工程意义：写入后**无任何读回路径**（连前四位、长度、指纹都拿不到），所以**无法比对“当前存的是哪个 token”**；审计只能靠 `metadata` 自行标记（如写入密钥版本号、轮换日期）。

## 注入与轮转

创建 Session 时通过 `vault_ids` 关联；运行时 Agent 自动获得该 Vault 全部 Credential 访问权。MCP server 鉴权即通过 Vault 配置（见 [[tools]]）。

**轮转必须先退场再入场**：同一个 MCP server URL 下**只允许一个 active 凭证**，直接为已有凭证的 server 再建一个会抢 **409 `conflict_error`**。因此正确顺序是：`archive`（或 `DELETE`）旧凭证 → 再 `POST` 新凭证。凭证**不能原地更新 Token**（既无 PUT/PATCH 端点，密文也读不回），这意味着轮转窗口内存在短暂的无可用凭证区间，别在活跃 Session 运行中做。

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST/GET | `/vaults` · `/vaults/{id}` | 创建 / 列出 / 获取 |
| POST | `/vaults/{id}/archive` | 归档（软删） |
| DELETE | `/vaults/{id}` | 删除（硬删） |
| ~~POST~~ | ~~`/vaults/{id}`~~ | **更新 Vault：官方文档未记载此端点**，详见下方 |
| POST/GET | `/vaults/{id}/credentials[/{cid}]` | 追加 / 列出 / 获取 credential |
| POST/DELETE | `/vaults/{id}/credentials/{cid}/archive` · DELETE | 归档 / 删除 credential |

### Vault 到底能不能改？

**本轮全量镜像后可以确认：`raw/cloud-agents/api/vaults/` 下只有 create / get / list / archive / delete 与五个 credential 子资源页，`raw/MANIFEST.tsv` 里也没有 `vaults/update` 条目，任何一页正文也未出现 `POST`/`PATCH`/`PUT /vaults/{vault_id}`。**

两说均不成立 —— **实测给出了第三种答案**：

> ✅ **[verified-by-api] 2026-08-15：`POST /cloud/vaults/{id}` 确实存在，但返 501 未开放**
>
> ```json
> { "error": { "type": "feature_not_available", "feature": "vault_update",
>              "available_from": "a future release",
>              "message": "Feature 'vault_update' is not available until a future release." },
>   "request_id": "...", "type": "error" }
> ```
>
> - 路由**已注册**（不是纯文本 404），但能力未交付；`PATCH` 同路径返 **405**，只有 POST 被路由
> - `POST /forward/vaults/{id}` 同样返 501 `vault_update`（但不带 `feature`/`available_from` 两字段）
> - 因此：旧结论说“有更新端点”对了一半（路由存在），新结论说“无”也对了一半（不可用）；
>   文档未收录该端点是**正确的**（未发布能力不入文档）
>
> **这条同时澄清了另一个误判**：`raw/cloud-agents/api/forward/vaults/delete.md` 错误码表里
> 那条 501「当前尚未开放的 Vault 字段更新能力」**不是从 update 页复粘的残留**，
> 而是实存的错误形态（Vault 资源簇共用同一张错误表）。

工程上仍**按「不可改」处理**：`display_name` 与 `metadata` 建后就锁死，要改只能新建 Vault 重建凭证。但**错误处理要预留 501 分支**：该能力将来上线时，同一请求会从 501 变成 200，把 501 当“永久不可用”硬编码会在升级后出错。

### 创建请求体（`POST /vaults`）

| 字段 | 类型 | 必选 | 说明 |
|------|------|------|------|
| `display_name` | string | **是** | ≤255 字符 |
| `metadata` | object | 否 | 自定义元数据 |

❗ **创建时不能带 `credentials`**：请求体携带该字段直接 400，错误消息为 `Field 'credentials' is not supported on vault create.`——凭证必须建完 Vault 后走独立接口追加。创建响应的 `credentials` 固定为 `[]`。

### 列表查询参数（`GET /vaults`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100，超限 400 |
| `page` | string | — | Claude 风格向后游标，**等价于 `after_id`** |
| `after_id` / `before_id` | string | — | 向后 / 向前翻页；与 `page` 三者**互斥** |
| `include_archived` | boolean | `false` | 默认不返回已归档 Vault |
| `name` | string | — | 按显示名称搜索 |

### 单体获取（`GET /vaults/{vault_id}`）的三个增量

1. **没有任何查询参数**——无 `include=`、无 `expand`、也无 `include_credentials`。想拿 Vault + 其凭证列表，**必须两次调用**（`GET /vaults/{id}` + `GET /vaults/{id}/credentials`）。
2. **响应字段里根本没有 `credentials` 键**（只有 `id`/`type`/`display_name`/`metadata`/`archived_at`/`created_at`/`updated_at`）——反向印证了本页既有结论：`credentials` **仅创建响应**返回且为空数组。
3. **Vault 对象无 `status` 字段**，判断是否归档只能看 `archived_at` 是否为 `null`。❗ 这与 [[memory-store]] 不同：后者同时有 `status:"active"|"archived"` **和** `archived_at`，写通用判断函数时不能假设所有资源都有 `status`。

404 错误消息文案为 `Vault '{vault_id}' was not found.`（权限不足与不存在**合并报 404**，不区分 403）。

> 对「密文整个键缺席」的印证情况：`vaults/get.md` **无法直接印证**——因为 Vault 对象本身不携带 `auth`/`credentials`，根本没有密文字段可谈。密文不回显的证据全部来自 credential 子资源的四个接口（create / get / list / archive credential）；既有结论不需修正。反过来看，既然 Vault 单体获取无展开参数，也就**不存在「用 `include=` 把密文展开出来」的后门**。

## Vault 级的 archive vs delete

| | `POST /vaults/{id}/archive` | `DELETE /vaults/{id}` |
|------|------|------|
| 语义 | **软删**：不再参与活跃使用，但仍可查询 | **硬删**：对象消失 |
| 响应 | 完整 Vault 对象，`archived_at` 与 `updated_at` 置为归档时间 | `{"id":"vault_…","type":"vault_deleted"}` |
| 事后能否 GET | **能**（列表需 `include_archived=true`，单体 GET 不受影响） | 不能，后续 404 |
| 能否恢复 | **官方无 unarchive 端点**（全量镜像下无此页）→ 归档大概率单向 `[inferred]` | 无 undelete，不可恢复 |
| 错误码 | 文档仅列 401 / 404——**但实测有 409**（见下） | 文档仅列 401 / 404 |
| 重复调用 | 已归档再归档 → **409 `invalid_request_error`（实测，不幂等）** | 重复删 → 404 |

> ❗ **[verified-by-api] 2026-08-15 —— 修正一条错误推断，并推翻“三方不一致”的说法**
>
> 本页曾从“`archive` 文档错误码表里没有 409”推导出「Vault 重复归档是幂等的」。
> **实测证伪了这个推断**：
>
> ```
> POST /cloud/vaults/{id}/archive   第一次 → 200
> POST /cloud/vaults/{id}/archive   第二次 → 409 invalid_request_error
>                                            "Vault is already archived."
> POST /cloud/memory_stores/{id}/archive 第二次 → 409 invalid_request_error
>                                            "Memory store is already archived."
> ```
>
> 所以 Vault 与 [[memory-store]] 行为**完全一致**（都是 409 `invalid_request_error`），
> 下表原先声称的“三种不一致”收敛为**两种**。
>
> **方法论教训（比这条事实本身更重要）**：官方错误码表**不完全**，
> “文档没列某个错误码”不能推出“该错误不会发生”。类似的「从缺失推存在」`[inferred]`
> 应一律视为低可信度，优先安排实测。

⚠️ **同一个 `archive` 动作在不同资源上的幂等性仍不一致**，写重试/幂等封装时必须逐个区分：

| 资源 | 重复归档的行为 |
|------|----------------|
| **Vault** | **409 `invalid_request_error`**（[verified-by-api] 2026-08-15） |
| [[memory-store]] | **409 `invalid_request_error`**（[verified-by-api] 2026-08-15） |
| Vault Credential | **409 `conflict_error`**（只能归档 active）[official-docs] |
| [[agent]] / [[environment]] / [[dream]] | 幂等 200 [official-docs] |
| [[deployment]] | **409 `conflict_error`** [official-docs] |
| Forward Template / Session | 409 `conflict_error`；Forward Schedule 是 409 但 `type` 为 `invalid_request_error` [official-docs] |

### 归档 Vault 的实际效果

官文只说「不再参与活跃使用，但仍可查询」，具体可核实的只有两条：

1. **冻结凭证写入**——向已归档 Vault 追加凭证返回 **409 `conflict_error`**（见上方创建凭证的三个 409 触发因）。
2. **从默认列表消失**——`GET /vaults` 默认 `include_archived=false`。

**已挂载的 Session 会受何影响（`vault_ids` 里引用了它）：官文未记载。** 归档页与删除页的错误码表都只有 401/404，**无 409「仍被活跃 Session 引用」**，也没说运行中 Session 能否继续取到注入的凭证。推断：删 / 归档都**不做引用检查**，会留下悬空引用；已注入到运行中沙箱的凭证可能因为已落地而仍可用，但新建 Session 会失败 `[inferred]`。生产上请先确认无活跃 Session 引用再动手。

### 删 Vault 是否级联删凭证：未记载

`DELETE /vaults/{id}` 的错误码表**既不因为存在 active 凭证而报 409，也没说凭证会被级联删除**。这是本轮三个硬删接口里唯一没写级联语义的：

| 资源 | delete 页对子资源的措辞 |
|------|------|
| [[memory-store]] | 明写「连同其下所有 memory 和 version 一并删除」 |
| [[skill]] | 明写「删除一个 Skill 及其全部版本」 |
| **Vault** | **仅「删除 Vault 并返回删除确认」，对 credential 一字未提** → 级联 `[inferred]` |

### 彻底清除误写入的凭证：推荐序列

因为密文**写入后无任何读回路径**（连指纹都拿不到），无法事后校验“存的到底是哪个 token”，所以删除动作必须做得保守：

1. 优先 **`DELETE /vaults/{id}/credentials/{cid}`**（凭证级硬删）——而不是 `archive credential`；归档只是停用，对象与密文仍在服务端（`include_archived=true` 能把对象查回来，只是密文不回显）。
2. 如整个 Vault 弃用，先**逐个 `DELETE` 凭证**，再 `DELETE /vaults/{id}`——因为 Vault 级删除的级联行为未文档化，不要赌它会帮你清子资源。
3. 不要用 `archive` 当合规手段：它的定位是「保留曾配过什么的证据」，与「彻底清除」目标相反。
4. 对照 [[memory-store]]：那边还有一个 version 级的 `redact` 可就地抹除历史内容；**Vault 域没有 redact 对应物**，因为它从不保存凭证的历史版本（既无版本链，也无就地轮换）。

## Credential 接口契约

### 创建（`POST /vaults/{vault_id}/credentials`）

| 字段 | 类型 | 必选 | 说明 |
|------|------|------|------|
| `auth` | object | **是** | 鉴权信息，三类枚举见上表；缺失或类型非法 → 400 |
| `display_name` | string | 否 | **兼容字段，不持久化**，响应固定 `null` |
| `metadata` | object | 否 | 省略时 `{}` |

成功返回 **200 OK**（注：不是 201），凭证**创建后立即为 `active`**（`archived_at:null`）。

限制与冲突：**一个 Vault 最多 20 个 active 凭证**。409 `conflict_error` 有三个触发因：Vault 已归档 / active 凭证数达上限 / **该 MCP server 已存在 active 凭证**。另有 400（`auth` 缺失或缺必需 auth 字段、`metadata` 非法）、401、404（Vault 不存在或无权访问）。

### archive 与 delete 的区别

| | `POST /credentials/{cid}/archive` | `DELETE /credentials/{cid}` |
|------|------|------|
| 语义 | **软停用**，对象保留 | **硬删除**，对象消失 |
| 响应 | 完整凭证对象，`archived_at` 置为归档时间，`updated_at` 刷新 | `{"id":"vcred_…","type":"vault_credential_deleted"}` |
| 事后可查 | 可——默认不入列表，传 `include_archived=true` 能查回，审计轨迹完整 | 不可——后续查询 404 |
| 状态限制 | **只能归档 active 凭证**，重复归档 → **409 `conflict_error`** | 文档只列 401/404，**未列 409**，即已归档凭证也能直接删 `[inferred]` |
| 合规场景 | 密钥轮转 / 临时吊销，需留存“曾配过什么”的证据 | 错误录入、彻底清除 |

> `archive` 是否释放“20 个 active”配额：官文未直说，但上限措辞为“active 凭证数”，推测归档后计入量释放 `[inferred]`。

### 凭证列表查询参数（`GET /vaults/{vault_id}/credentials`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100，超 100 返回 400 |
| `page` | string | — | Claude 风格向后游标，**等价于 `after_id`** |
| `after_id` / `before_id` | string | — | 与 `page` 三者**互斥**，同传多个 → 400 |
| `include_archived` | boolean | `false` | 默认不返回已归档凭证 |
| `name` | string | — | ⚠️ 名为 `name`，实际是**按 MCP 服务器 URL 搜索**（不是按 `display_name`——后者根本不持久化） |

响应信封：`{data, next_page, first_id, last_id, has_more}`（比 Skill 版本列表多了 `first_id`/`last_id`，可双向翻页）。单条获取 `GET /credentials/{cid}` 错误码仅 401 / 404。

> 错误类型差异提醒：Vault 域的 409 用 **`conflict_error`**，而 [[memory-store]] 域的 409 用 `invalid_request_error`。同一套 API 下 `type` 不统一，客户端判断冲突请以 **HTTP 状态码**为主，勿仅匹配 `type`。

## 交叉引用

- [[session]] — 通过 `vault_ids` 注入凭据（删/归档 Vault 不做引用检查）
- [[tools]] — MCP server 鉴权引用 Vault
- [[cloud-use]] — `mcp_oauth` 授权阿里云 OpenAPI MCP
- [[memory-store]] — 对比：有 status 字段、有 redact、重复归档报 409、delete 明写级联
- [[skill]] — 对比：无 archive 只能硬删
- [[file]] — 对比：删除有 409 引用保护，Vault 没有
- [[webhook]] — `vault.*` / `vault_credential.*` 事件已从 2026-08-15 官方事件目录移除（见该页 [disputed]），请勿依赖
- [[api-conventions]] — ID 前缀与错误约定

## 来源

- raw/cloud-agents/vaults.md [official-docs] 2026-08-15
- raw/cloud-agents/api/vaults/schemas.md [official-docs] 2026-08-15（Vault / Credential 对象与 auth 类型）
- raw/cloud-agents/api/vaults/create.md [official-docs] 2026-08-15（必填性、credentials 字段拒绝、错误消息）
- raw/cloud-agents/api/vaults/list.md [official-docs] 2026-08-15（查询参数与游标互斥规则）
- raw/cloud-agents/api/vaults/create-credential.md [official-docs] 2026-08-15（auth 必填、200 而非 201、密文键省去、上限 20 active、同一 MCP server 唯一 409）
- raw/cloud-agents/api/vaults/get-credential.md [official-docs] 2026-08-15（单条获取，响应不含密文，仅 401/404）
- raw/cloud-agents/api/vaults/list-credentials.md [official-docs] 2026-08-15（limit 1–100、page≡after_id、include_archived、`name` 按 MCP server URL 搜索）
- raw/cloud-agents/api/vaults/delete-credential.md [official-docs] 2026-08-15（vault_credential_deleted 信封、无 409）
- raw/cloud-agents/api/vaults/archive-credential.md [official-docs] 2026-08-15（archived_at 置位、重复归档 409 conflict_error）
- raw/cloud-agents/api/vaults/get.md [official-docs] 2026-08-15（无查询参数/无展开项、响应无 credentials 键、无 status 字段仅 archived_at、404 文案）
- raw/cloud-agents/api/vaults/archive.md [official-docs] 2026-08-15（归档后仍可查询、archived_at+updated_at 置位、错误码仅 401/404 无 409）
- raw/cloud-agents/api/vaults/delete.md [official-docs] 2026-08-15（vault_deleted 信封、错误码仅 401/404、未提凭证级联与引用冲突）
