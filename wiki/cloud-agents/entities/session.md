# Session（执行实例）

> Agent 的运行工作区：把 [[agent]] 快照、[[environment]]、可选资源（文件/GitHub 仓库/Memory Store）与 [[vault]] 凭证绑定在一起。新 Session 初始为 `idle`，发送事件后开始执行。

## 概述

Session（前缀 `sess_`，`type:"session"`）在创建时**固定 Agent 的一个版本快照**，后续修改 Agent 不影响它。一个 Agent 可关联多个活跃 Session。

## 字段参考

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` / `type` | string | `sess_` 前缀 / `"session"` |
| `agent` | object | 固定的 Agent 快照（裁剪 metadata/时间戳，`instructions`→`system`；`agent.model` 含只读 `effective_context_window`） |
| `environment_id` | string | 运行环境 |
| `status` | string | `idle`/`running`/`rescheduling`/`canceling`/`terminated` |
| `title` | string\|null | 标题 |
| `metadata` | object | 业务元数据 |
| `environment_variables` | object | 会话级环境变量（响应为 JSON 对象，请求用单字符串） |
| `resources` | array | 挂载的 file / github_repository / memory_store |
| `vault_ids` | string[] | 挂载的 Vault ID |
| `deployment_id` | string\|null | 由 [[deployment]] 创建时回指 |
| `outcome_evaluations` | array | Outcome 评估结果，新 Session 为 `[]` |
| `stats` | object | `active_seconds` / `duration_seconds` |
| `usage` | object | **新增回归**：含 `total_credits`；无 usage 数据的 Session 省略本字段 |
| `archived_at` / `created_at` / `updated_at` | string\|null | — |

> 已移除旧字段：`agent_id`、`turn_status`、`memory_store_ids`。旧创建字段 `environment`、`delta_flush_interval_ms`、`memory_store_ids`、`vaults` 不再支持；`environment_variables` 已重新启用。
>
> ⚠️ **2026-08-15 修正**：`usage` 不再属于已移除字段（旧结论失效）—— 它以 `usage.total_credits` 形式回归，但 Thread 响应仍不包含 `usage`（见 [[managed-agents-threading]]）。

## 创建请求体（`POST /sessions`）

| 字段 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `agent` | string\|object | **是** | Agent ID，或 `{id, type:"agent"（必填）, version?}` 锁版本 |
| `environment_id` | string | **是** | 已存在的 `env_` 前缀 ID |
| `title` | string\|null | 否 | 标题 |
| `metadata` | object | 否 | 业务元数据 |
| `environment_variables` | **string** | 否 | 请求侧是单字符串（不是对象），见下方校验；**self-hosted 不支持** |
| `resources` | array | 否 | 挂载 file / github_repository / memory_store |
| `vault_ids` | array | 否 | 本 Session 可用的 Vault ID |

### `memory_store_ids` 已确认废弃（矛盾收敛）

`api/sessions/create.md` 的请求体表**没有** `memory_store_ids`，并在正文明确列出四个不支持的旧字段：`environment`、`delta_flush_interval_ms`、`vaults`、`memory_store_ids`，且指定「挂载 Memory Store 请使用 `resources[]` 中的 `type:"memory_store"`」。

因此此前「SDK 文档仍列 `memory_store_ids` 为可用参数」的说法**判定为 SDK 文档滞后**，Cloud Agents REST API 端已废弃该字段，本页与 [[memory-store]] 的结论一致，`[disputed]` 收敛 [official-docs]。

> ✅ **[verified-by-api] 2026-08-15：已实测确认为硬拒，不是静默忽略**
>
> ```
> POST /cloud/sessions  {"agent":"agent_...","environment_id":"env_...",
>                        "memory_store_ids":["memstore_..."]}
> → 400 invalid_request_error
>   "Field 'memory_store_ids' is not supported."
> ```
>
> 这一点很重要：它是**显式报错**而不是静默丢弃，所以从 SDK 旧写法迁移时不会出现
> “调用成功但 Memory Store 没挂上”的隐形故障 —— 会直接 400。
>
> 对比组（同一轮实测）：`POST /forward/templates` 传编造字段 `zzz_bogus_field_xyz`
> 却返 **201 并静默丢弃**（回显里无该字段）。可见**本 API 对未知字段的处理不统一**：
> Managed Session 侧严格报错，Forward Template 侧静默忽略。在 Forward 侧写集成时，
> **不能拿“请求成功”当作字段生效的证据，必须回读响应确认字段被回显**。

### `environment_variables` 校验规则

| 规则 | 值 |
|------|-----|
| 请求格式 | 单字符串，`KEY=VALUE` 之间用 `;` 分隔（也接受换行或全角 `；`）；响应侧返回 JSON 对象 |
| 变量名 | 必须匹配 `[A-Za-z_][A-Za-z0-9_]*` |
| 保留名（拒绝） | `SERVER_ENDPOINT`、`USER_ID`、`WORK_DIR` |
| 保留前缀（拒绝） | `CAW_`、`QODER_` 开头的任意名称 |
| 单个 value | ≤ 8 KiB |
| 总量 | ≤ 64 条，且总字节 ≤ 64 KiB |
| 违规后果 | 重复键 / 格式错误 / 在 self-hosted Environment 上使用 → 400 `invalid_request_error` |

### 创建错误码要点

| HTTP | type | 触发条件 |
|------|------|------|
| 400 | `invalid_request_error` | 缺必填字段、使用不支持的旧字段、资源非法 |
| 404 | `not_found_error` | Agent / Environment / File / Memory Store / Vault 不存在；**ID 缺前缀（如 `agent_`/`env_`）也归为 404 而非 400** |
| 409 | `invalid_request_error` | 引用的文件未 ready，或资源路径/ID 冲突（注意是 409 配 `invalid_request_error`，见 [[api-conventions]]） |

## usage.total_credits（消耗快照）

| 字段 | 类型 | 语义 |
|------|------|------|
| `usage.total_credits` | number | 本 Session 中**所有已记录模型调用**累计消耗的 Credits |

使用要点：

- **向下取整**，最多 2 位小数（不是四舍五入）：`7.6681` → `7.66`。
- JSON number 不保证末尾零：`1.20` 可能返回为 `1.2`。
- **是快照值而非增量**：重复查询时应按 Session ID **覆盖**本地记录，切勿再次累加（否则计费统计会重复放大）。
- 只计**模型调用**，**不含沙箱运行时长**的消耗 —— 完整计费口径见 [[ca-billing]]。
- 逐次（而非累计）归因用 `span.model_request_end.model_usage.credits`（见 [[event]]）。

## 可变字段集（`POST /sessions/{id}`）

Session 常被当成「创建后不可变」的对象，但 update 端点存在**三个**可写字段，其中第三个反直觉：

| 字段 | 可改 | 语义 |
|------|------|------|
| `title` | ✓ | 传 `null` **清空**标题 |
| `metadata` | ✓ | merge-patch：对象内 `null` 删 key；❗ **顶层 `metadata: null` 是 no-op**（与 [[deployment]] 的「清空全部」相反，见 [[api-conventions]]） |
| `agent` | ✓ **仅 `tools` 与 `mcp_servers`** | **Session 中途改 Agent 能力**：出现时为整体替换；传其他 Agent 字段 → 400 |
| `vault_ids` | ✗ **携带会被拒绝** | 它出现在 Session 公开形态里，但**只读**；请求体包含它 → 400 |
| `delta_flush_interval_ms` | ✗ | 同样不支持 |
| `environment_id` / `resources` / `environment_variables` / `agent.model` / `agent.system` / `status` / `deployment_id` | ✗ | 不在请求体表中；换环境或换模型只能**新建 Session**。`resources` 走专用的 `/resources` 端点（仅 file 可追加） |

❗ **这里有一个容易误读的边界**：可以中途改 `agent.tools` / `agent.mcp_servers`，并不意味着 Session 重新绑定了 Agent 的新版本 —— 它修改的是 **Session 自己持有的那份快照**，不会写回 [[agent]]，也不产生 Agent 版本快照 [inferred]。反之，改 Agent 也不影响已有 Session。

错误码：400 `invalid_request_error`（字段不支持 / Agent 更新字段不支持 / `metadata must be an object`）、404 Session 不存在。若新的 `agent.tools` 含 `browser_toolset_20260714`，**必须带 `x-qoder-beta: browser-use-2026-07-14`**，否则 400；能力不可用 → 503 `feature_not_available`。

## 归档（软删）vs 删除（硬删）

Session 是少数**两种移除路径都有**的资源（跨资源对照见 [[api-conventions]]）：

| | `POST /sessions/{id}/archive` | `DELETE /sessions/{id}` |
|------|------|------|
| 响应 | 200 + **完整 Session 对象**（`archived_at` 已填） | 200 + **墓碑体** `{"id":"sess_...","type":"session_deleted"}` |
| 事后可 GET | ✓（仅从默认列表消失，需 `include_archived=true`） | ✗ 404 [inferred] |
| 可恢复 | ✗ 无 unarchive 端点 | ✗ |
| 错误码 | 401 / 404（**无 409** —— 重复归档未记载报错） | 401 / 404 |

❗ **归档不改 `status`**：官方明确「归档会设置 `archived_at`；`status` 字段本身不会变为 `"archived"`」—— 归档后依旧可能是 `idle`。**判归档必须看 `archived_at`，不能看 `status`**；`statuses` 过滤器也没有 `archived` 枚举。归档后 Session 已是终态：调 cancel 返 404、追加 resource 返 409（见上下文）。

## 状态与取消

状态机见 [[session-lifecycle]]。要点：向 `running` 的 Session 发 `user.message` 返回 **409**（须等 `session.status_idle` 或先 cancel）。cancel 对 `idle` 是幂等 no-op（200）；对 `running` 中断当前 turn（202），响应固定 `{"status":"canceling"}`，随后回到 `idle` 仍可复用。仅 `archived`（`archived_at` 非空）与 `terminated` 是终态。

> ⚠️ **已归档 Session 调 cancel 返 404**（不是 409），cancel 响应也不是完整 Session 对象而是三字段轻量体。详见 [[session-lifecycle]]。

## 资源挂载（resources）

创建时通过 `resources[]` 挂载，也可创建后追加（追加仅支持 file）：

- **file**：`file_id`（须 ready）+ 可选 `mount_path`（默认 `/mnt/session/uploads/<file_id>`），见 [[file]]
- **github_repository**：`url` + `authorization_token`（仅写入）+ 可选 `mount_path`/`checkout`，见 [[github-integration]]
- **memory_store**：`memory_store_id` + `access`（`read_write`/`read_only`）+ 可选 `instructions`（≤ **4096 字符**），见 [[memory-store]]

> ⚠️ **Self-hosted Environment 当前完全不支持 Session resources**（也不支持 `environment_variables`）—— 需要挂载文件/仓库/记忆的任务只能跑在 `cloud` 环境上，见 [[self-hosted-environment]]。

### type 枚举与「能不能运行中挂载」（高频问题）

官方 `type` 枚举只有 **3 个**：`file`、`github_repository`、`memory_store`。但**三者的可变更能力完全不对等**：

| type | 创建时挂载 | **运行中追加**（add） | 更新（update） | 卸载（delete） |
|------|-----------|-------------------|---------------|---------------|
| `file` | ✓ | **✓ 唯一可追加的类型** | ✗ | ✓（按 `sesr_` ID） |
| `github_repository` | ✓ | **✗ 必须创建时挂载** | ✓ 仅轮转 `authorization_token` | ✓（按 `sesr_` ID） |
| `memory_store` | ✓ | **✗ 必须创建时挂载** | ✗ | ⚠️ 见下方说明 |

结论：**运行中动态挂载只对 `file` 成立**——`POST /resources` 明确只接受 `type:"file"`，传其他值直接 400 `"Field 'type' must be 'file'."`。需要换仓库或换 Memory Store 只能**新建 Session**。

> 🔍 **`memory_store` 能否卸载：[inferred]**。schemas 明确写「Memory Store resource **不包含 `id`、`created_at`、`updated_at`**」，而 delete/get/update 均以 `sesr_` 前缀的 `resource_id` 寻址。因此推断 memory_store 资源**无法通过 `DELETE /resources/{rid}` 移除**（拿不到可用 ID）。官文未直说，依赖此行为前请实测。

> **数量上限：官方未记载**。raw 层对 `resources[]` 未给出条数上限或总体积限制，只有 list 接口的分页 `limit` 上限 100（那是分页限制，不是挂载限制）。

### 资源端点明细

Resource ID 前缀 **`sesr_`**。

| 方法 | 路径 | 要点 |
|------|------|------|
| POST | `/sessions/{sid}/resources` | 追加，**仅 `type:"file"`**。必填 `type`+`file_id`，可选 `mount_path` |
| GET | `/sessions/{sid}/resources` | 游标分页：`limit`（默认 20，1–100）、`page`、`before_id`、`after_id`（`page` 与后两者互斥） |
| GET | `/sessions/{sid}/resources/{rid}` | 按 ID 获取单个 |
| **POST** | `/sessions/{sid}/resources/{rid}` | 更新。**是 POST 而非 PATCH/PUT**；当前只支持为 `github_repository` 轮转 token，必填 `authorization_token`，**响应不回 token** |
| DELETE | `/sessions/{sid}/resources/{rid}` | 移除，返回 `{"id":"sesr_...","type":"session_resource_deleted"}`（而非完整对象） |

### 资源错误码

| HTTP | type | 触发条件 |
|------|------|---------|
| 400 | `invalid_request_error` | `type` 不是 `file`、缺 `file_id`、`mount_path` 非法；update 时目标不是 `github_repository` 或缺 `authorization_token` |
| 401 | `authentication_error` | PAT 无效或过期 |
| 404 | `not_found_error` | Session / file / resource 不存在（文案分别为 `Session '...'`、`File '...'`、`Session resource '...' was not found.`） |
| 409 | `invalid_request_error` | **Session 已归档或已终止**、**文件未 ready**，或**该 file 已挂载到当前 Session**（同一 file 不可重复挂载） |

→ 实践：上传后先轮询 File 至 ready 再挂载；重试 add 前先 list 确认是否已挂，否则撞 409。

## Threads（Managed Agents）

配置 `multiagent` 的 Session 可含协调器主线程与子线程（`sthr_`，`type:"session_thread"`，含 `parent_thread_id`/独立 Agent 快照/状态）。线程有自己的 list/get/events/stream/archive 五个端点，且分页能力比 Session 级弱（无 `order`/`types`/时间过滤）。完整契约见 [[managed-agents-threading]]。

## 事件与端点

通过 Events API 发送 `user.message` 等事件、SSE 流实时读取，见 [[event]] 与 [[sse-event-stream]]。

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/sessions` | 创建（`agent`+`environment_id` 必填） |
| GET | `/sessions` · `/sessions/{id}` | 列出 / 获取，查询参数见下 |
| POST | `/sessions/{id}` | 更新（仅 `title` / `metadata` / `agent.tools` / `agent.mcp_servers`） |
| POST | `/sessions/{id}/archive` · `/cancel` · DELETE `/sessions/{id}` | 归档（软）/ 取消 / 删除（硬，返墓碑体） |
| POST | `/sessions/{id}/events` | 发送事件，body `{"events":[...]}`；返回 `{"data":[...]}` |
| GET | `/sessions/{id}/events` | 历史分页（**带 `Accept: text/event-stream` 会变 SSE**） |
| GET | `/sessions/{id}/events/stream` | SSE 流，`Last-Event-ID` 请求头续传 + `event_deltas[]` 增量 |
| POST/GET | `/sessions/{id}/resources` | 追加（仅 file）/ 列出 |
| GET/POST/DELETE | `/sessions/{id}/resources/{rid}` | 获取 / 更新（POST，仅轮转 GitHub token）/ 删除 |
| GET | `/sessions/{id}/threads` · `/threads/{tid}` | 列出（主线程优先）/ 获取 |
| GET | `/sessions/{id}/threads/{tid}/events` · `/threads/{tid}/stream` | 线程事件分页 / SSE（注意是 `/stream`） |
| POST | `/sessions/{id}/threads/{tid}/archive` | 归档子线程（主线程返 409） |

### 列表查询参数（`GET /sessions`）

`limit`（默认 20，1–100）、`page`、`order`（`desc` 默认 / `asc` —— **Session 是少数支持显式排序方向的列表接口**）、`include_archived`、`statuses`（string 或数组，取 `running`/`idle`/`rescheduling`/`terminated`；归档态不在此枚举，单独用 `include_archived`）、`agent_id`、`agent_version`、`deployment_id`、`memory_store_id`（筛选挂载了指定 Store 的 Session）、`created_at[gt|gte|lt|lte]`（RFC 3339，**四个比较符齐全，比其他资源只有 gte/lte 更细**）。

## 交叉引用

- [[agent]] — 绑定的配置快照；[[environment]] — 运行容器
- [[event]] / [[sse-event-stream]] — 事件收发与流式
- [[session-lifecycle]] — 状态机与取消语义
- [[file]] / [[github-integration]] / [[memory-store]] / [[vault]] — 可挂载资源与凭据
- [[managed-agents-threading]] — 子线程；[[deployment]] — 定时创建 Session
- [[api-conventions]] — 分页/错误/ID 前缀

## 来源

- raw/cloud-agents/sessions.md [official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/schemas.md [official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/create.md（请求体必填性、`memory_store_ids` 废弃依据、`environment_variables` 校验、self-hosted 不支持 resources、404/409 语义）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/list.md（`order`、`statuses`、`created_at[gt|gte|lt|lte]` 等查询参数）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/add-resource.md（追加仅限 `type:"file"`、默认 mount_path、4xx/409 触发条件）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/list-resources.md（`sesr_` 前缀与游标分页参数）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/get-resource.md（单个资源读取与 404 文案）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/update-resource.md（POST 语义、仅 `github_repository` 轮转 token、响应不回 token）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/delete-resource.md（`session_resource_deleted` 响应形式）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/send-event.md（发送端点与 409 冲突）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/cancel.md（200/202 区分、已归档返 404）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/update.md（可变字段仅 title/metadata/agent.tools/agent.mcp_servers、`vault_ids` 只读、顶层 `metadata:null` 为 no-op）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/archive.md（`archived_at` 填充但 `status` 不变为 archived、错误表无 409）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/delete.md（硬删返墓碑体 `session_deleted`）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/get.md（按 ID 读取，无额外查询参数；嵌套 agent 遵循 Session 嵌入 agent 规则）[official-docs] 2026-08-15
