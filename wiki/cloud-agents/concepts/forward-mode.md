# Forward Mode（受管交付层）

> 构建在 Managed Mode 之上的受管交付层：管理员用「企业 / 模板 / 身份」三级配置预设好 Agent 形态与资源，调用方只需传 `template_id` + `identity_id` 即可使用 Agent，无需关注底层运行时。自带 IM 渠道接入、定时触发与终端用户身份隔离。

## 概述

Forward Mode 面向 SaaS 产品方、业务集成方与面向 C 端/大量调用方的团队。相比直接用 [[agent]] + [[session]]（Managed Mode），Forward 把「Agent 怎么配」下沉到 Template，把「谁在用」抽象为 Identity，调用侧极简。

所有 Forward 接口位于独立网关前缀 **`/api/v1/forward/*`**（区别于 `/api/v1/cloud/*`）。

## 三级配置模型

| 层级 | 载体 | 职责 |
|------|------|------|
| 企业级 | 系统预设 | 全局默认、资源池、权限基线 |
| 模板级 | **Template**（`tmpl_`） | Session 创建的基线：model、system、tools、mcp_servers、skills、multiagent、vault、files、环境变量 |
| 身份级 | **Identity Config**（`cfg_`） | 某 Identity 在某 Template 下的用户级覆盖，优先级最高 |

合并顺序：企业级 → Template → Identity Config → **Effective Config**（编译后运行配置，`GET /identities/{id}/templates/{tid}/effective`，带 `effective_hash`）。

## Template（模板）

`POST /forward/templates`。关键字段：`name`（1–256，租户内唯一）、`model`（必填，支持 string 或 `{id, effort, context_window}` 对象，`effort` 枚举 `none`/`low`/`medium`/`high`/`xhigh`/`max`）、`environment_id`（必填）、`description`（≤2048 字符）、`system`（≤10万字符）、`tools`（≤128，类型 `agent_toolset_20260401`/`browser_toolset_20260714`(Beta)/`mcp_toolset`/`custom`）、`mcp_servers`（≤20）、`skills`（≤20，`type`=`custom`/`qoder`）、`multiagent`（`type:coordinator`，`agents` 1–20 项，支持 `{"type":"self"}`）、`vaults`（按 Vault ID 组织）、`files`（按 file ID 组织，`mount_path` 由 Forward 注入到 `/data/workspace/<文件名>`）、`github_repositories`（≤20 项，binding key 格式 `[A-Za-z][A-Za-z0-9_-]{0,63}`，含 `url`(必填)/`authorization_token`(write-only，≤8192 bytes)/`mount_path`）、`environment_variables`、`metadata`。`status` 为 `active`/`archived`。支持 get/list/update/archive/clone（**无 delete** —— 可改字段与移除语义见下文「资源移除语义」与「可变字段集」两节）。

`tools[]` 内部结构：`agent_toolset_20260401` 支持 `enabled_tools`（白名单，内置工具 `Bash`/`Read`/`Write`/`Edit`/`Glob`/`Grep`/`WebFetch`/`WebSearch`/`DeliverArtifacts`）、`disallowed_tools`（黑名单）、`configs[]`（单工具 `enabled`+`permission_policy`，type=`always_allow`/`always_ask`/`always_deny`）。`browser_toolset_20260714` 需携带 `X-Qoder-Beta: browser-use-2026-07-14` header，只接受 `type` 字段。详见 [[tools]]。

Template list（`GET /forward/templates`）查询参数：`status`（`active`/`archived`）、`limit`、`after_id`/`before_id`（互斥）；响应返回摘要（`id`/`name`/`description`/`status`/时间戳）而非完整配置对象。

> ⚠️ **[disputed] 2026-08-15**：`natural-language-schedule-management.md` 要求在 Template 顶层传 `managed_tool_config.enabled_tools`（值如 `create_forward_schedule`/`list_forward_schedules`/`delete_forward_schedule`）来开启定时任务托管工具。经逐页核对：`api/forward/templates/create.md` 请求体字段表（`name`/`model`/`environment_id`/`description`/`system`/`tools`/`mcp_servers`/`skills`/`multiagent`/`vaults`/`files`/`github_repositories`/`environment_variables`/`metadata`）**不含 `managed_tool_config`**；`identities/upsert-config.md` 的 `identity_config` 字段表（`system`/`model`/`tools`/`mcp_servers`/`skills`/`toolsets`/`agent_metadata`/`vaults`/`files`/`github_repositories`）**亦不含该字段**。注意区分：`tools[].enabled_tools`（`agent_toolset_20260401` 内置工具白名单，如 `Bash`/`Read`）是**已文档化的不同字段**。结论：`managed_tool_config.enabled_tools` 在叙事页中有效但在正式 API schema 中缺失——可能尚未进入 schema 或通过其他机制设置。以叙事页为准先试（见 [[nl-schedule-management]]）。

> ✅ **[verified-by-api] 2026-08-15 —— 上述 `[disputed]` 已定案：字段真存在且受严格校验，是 API schema 文档缺漏**
>
> 判定关键在先立对照组：`POST /forward/templates` 传编造字段 `zzz_bogus_field_xyz`
> 会 **201 但回显里无该字段**（静默丢弃）—— 所以“能创建成功”证明不了任何事，
> **必须看回显**。而 `managed_tool_config`：
>
> ```
> POST /forward/templates {..., "managed_tool_config":{"enabled_tools":[...]}}
> → 201，回显 managed_tool_config: {"enabled_tools":["create_forward_schedule",
>                                            "list_forward_schedules"]}
> GET  /forward/templates/{id}
> → 回显键列表含 managed_tool_config（已持久化，不是回声）
> ```
>
> 且它**受严格枚举校验**，实测支持集恰好三个：
>
> | 值 | 结果 |
> |----|------|
> | `create_forward_schedule` | ✅ |
> | `list_forward_schedules` | ✅ |
> | `delete_forward_schedule` | ✅ |
> | `update_forward_schedule` | ❌ 400 `... is unsupported` |
> | `get_forward_schedule` | ❌ 400 |
> | `cancel_/pause_forward_schedule`、`create_forward_batch`、`list_forward_sessions`、`create_forward_session` | ❌ 400 |
>
> **工程后果**：自然语言托管的 Agent 能**建/列/删**定时任务，但**不能改**（无 `update_`）也**不能单查**（无 `get_`）。
> “修改一个已有定时任务”在该模式下只能表达为删除 + 重建，设计对话流时必须考虑这个限制。
>
> 附带实测到的两个 Template 约束（文档未提）：
> 1. **`environment_id` 是创建必填** —— 不传直接 400 `environment_id is required`，
>    而官网 `create.md` 的示例请求体**根本没有这个字段**（照示例抄会直接失败）
> 2. **Template 名称全局唯一** —— 重名创建返 **409** `template name "..." already exists`

### Template 克隆

`POST /forward/templates/{template_id}/clone`，成功返回 **200 OK**（注意不是 201）+ 完整的新 Template 对象。请求体只有两个可选字段：

| 字段 | 必填 | 缺省行为 |
|------|------|---------|
| `name` | 否 | 使用 `<源名称> Copy <随机短 ID>` |
| `description` | 否 | 沿用源 Template 的 description |

**复制什么 / 不复制什么**：

| | 内容 |
|---|---|
| ✅ 复制 | 源 Template 的 **Agent 配置**（`model`/`system`/`tools`/`mcp_servers`/`skills`）与 **Session 默认配置**（`environment_id`/`vaults`/`files`/`environment_variables`/`metadata`）；`vaults` 连同 `{"enabled":true}` 启用状态一起复制 |
| 🆕 新生成 | `id`（新 `tmpl_`）、`created_at`/`updated_at`；未传 `name` 时的自动命名 |
| ❌ 不复制 | **Identity Config 记录** —— 身份级覆盖（三级配置模型的第三层）不跟随克隆，副本对所有 Identity 都是纯 Template 基线 |

`status`：响应示例为 `active`。错误码：**409 `conflict_error`**（新 `name` 已存在，与 Template `name` 租户内唯一一致）、404（源 Template 不存在）、400（克隆请求不合法）、401 `authentication_required`。支持可选 `Idempotency-Key`。

> 待澄清：官文未说明能否克隆 `status=archived` 的源、副本是否恒为 `active`；`github_repositories` 未出现在克隆响应示例中，其 write-only `authorization_token` 是否随克隆复制亦未说明 `[inferred]` —— 若模板依赖仓库绑定，克隆后请回读 `GET /forward/templates/{id}` 确认。

## Effective Config（编译结果）

`GET /forward/identities/{identity_id}/templates/{template_id}/effective`：返回 Template 基线叠加 Identity Config 后的**运行时有效配置**（`type:"effective_spec"`）。

**合并规则**：
- 合并顺序：企业级默认 → Template → Identity Config（字段级覆盖）→ **Effective Config**
- 没有 Identity Config 时按**空覆盖层**处理（等同于纯 Template 配置）
- 响应**不含** `enabled`、`op` 等 DSL 字段——这些仅存在于 Identity Config DSL 层（`GET .../config`）
- 默认 Memory Store 注入由创建 Session 流程处理（不在 effective 响应中体现）
- 400：编译失败；422：运行时配置校验失败

响应字段：`type:"effective_spec"`、`agent_effective_hash`、`session_effective_hash`、`effective_hash`（三个 SHA256，可用于检测配置是否变化）、`agent`（编译后 model/system/tools/mcp_servers/skills）、`session`（`environment_id`/`vault_ids`/`resources`）。

> ⚠️ **`GET .../config`**（存储的 Identity Config DSL）vs **`GET .../effective`**（编译结果）是两个不同端点：Config 含 DSL 字段（如 `system.mode="append"`），Effective 是最终运行值。

## Identity（身份）生命周期操作

`POST /forward/identities`，前缀 `idn_`。表示集成方产品中的一个 C 端用户，用于收敛 Session、配置、资源与审计上下文。字段：`external_id`（必填，非空非纯空白）、`name`（可选，非空非纯空白）、`enabled`（默认 true）、`metadata`（建议 ≤16 key）。响应含 `identity_type`（普通 Identity 返回 `normal`）。List 查询（`GET /forward/identities`）：`external_id`、`identity_ids`（逗号分隔或重复参数，≤100）、`search`（匹配 ID/名称/外部 ID）、`enabled`、`limit`（>100 静默截断为 100）、`after_id`/`before_id`（互斥）。

> ⚠️ Identity 不是 Qoder 登录账号，也不是 IAM user；真实终端用户认证仍由集成方负责。

Identity 是 Forward 里**唯一既能硬删又承载审计上下文**的对象，且有 `disable` / `clear` / `DELETE` 三级递进的移除手段（差异见下文「资源移除语义」）。

### Identity 动作端点

| 端点 | 说明 |
|------|------|
| `POST /forward/identities/{id}/enable` | 启用，返回 `{id, enabled:true}`；admin Identity 返回 409 `ADMIN_IDENTITY_READ_ONLY` |
| `POST /forward/identities/{id}/disable` | 停用，返回 `{id, enabled:false}`；停用后不能执行需要启用的操作；admin 同上 409 |
| `POST /forward/identities/{id}/clear` | 清理（归档）Identity 的所有配置、Schedule、Session、资源绑定；Identity 本体保留，可继续新建 Session；正在运行的 Schedule Run 阻止清理（409）；admin Identity 只读（409） |
| `POST /forward/identities/admin/ensure` | 幂等获取/创建管理员 Identity（`identity_type:"admin"`、`external_id:"__qca_admin_identity__"`）；系统管理不可通过普通接口修改 |
| `GET /forward/identities/stats` | 汇总统计：`total_identities`、`active_identities`（7天内活跃）、`total_agents`（实为 Template 数）、`total_sessions` |
| `GET /forward/identities/{id}/agents` | 列出该 Identity 使用过的 Template 及 Session 统计：`template_id`/`template_name`/`session_count`/`last_active_at`（无分页） |
| `GET /forward/identities/{id}/templates` | 列出 Identity Config（按 Template 维度）：`status`（`active`/`archived`）、`limit`/`after_id`/`before_id`；同一 Identity+Template 最多一条 active Config；游标基于 Config ID 非 Template ID |
| `GET /forward/identities/{id}/templates/{tid}/config` | 获取存储的 Identity Config DSL（非编译结果）；返回 `identity_config` 对象（含 DSL 字段如 `system.mode`） |
| `GET /forward/identities/{id}/templates/{tid}/effective` | 获取编译后的 Effective Config（见上方章节） |

**clear 操作返回摘要**：`identity_configs_archived`、`resource_bindings_archived`、`identity_owned_resources_archived`、`schedules_archived`、`schedule_runs_skipped`、`sessions_archived`。

## Identity Config（用户级覆盖）

`POST /forward/identities/{identity_id}/templates/{template_id}/config`（不存在则创建，存在则更新 active 配置）。`identity_config` 是存储的**覆盖 DSL**（非编译结果），可覆盖：`system`（append/replace）、`model`（支持 string 或 `{id, effort, context_window}` 对象）、`tools`、`mcp_servers`、`skills`、`toolsets`、`agent_metadata`（Agent 侧）与 `vaults`、`files`、`github_repositories`（Session 侧）。**不支持覆盖 `environment_id`**（传入返回 400）。`github_repositories` 为 keyed overlay，可覆盖 Template 同名 binding 或新增 binding，合并后最多 20 个启用项，`authorization_token` 为 write-only。

更新语义：字段缺省=保留；非 null=更新；`null`=删除该覆盖恢复继承。资源型 map（skills/vaults/files/github_repositories）以资源 ID 为 key，`{"enabled":false}` 显式禁用、`null` 恢复继承。`metadata` 传对象=整体替换，`null`=清空。

## Forward Session

`POST /forward/sessions`（由 `identity_id` + `template_id` 创建），前缀 `sess_`。关键字段：`identity_id`、`template`（摘要含 `id`/`name`/`model`/`version`）、`source_type`（`api`/`im`/`schedule`/`batch`）、`status`（`idle`/`running`/`rescheduling`/`canceling`/`terminated`）、`title`、`config.environment_variables`、`stats`（`active_seconds`/`duration_seconds`）、`usage.total_credits`（仅新创建的 Session 返回，历史 Session 可能省略）、`archived_at`。创建时可选传 `resources`（session 级文件挂载：`type:"file"` + `file_id` + `mount_path`，文件须已通过 Files API 上传）。`source_type` 由 Forward 设置，请求体不接受。错误码含 422 `runtime_config_invalid`（Effective 运行时配置不合法）。

`incremental_streaming_enabled` 为兼容保留的旧版流式开关，创建后不可改；新接入应使用 `event_deltas[]` 查询参数（若前者设为 `true`，后者不生效）。事件模型与 Cloud Session 同构（见 [[event]]），支持 send/list/stream(SSE) 事件、增量流式（`agent.message_start`/`content_block_delta` 等 6 类顶层增量事件）。客户端可发 `user.message`/`interrupt`/`tool_confirmation`/`tool_result`/`custom_tool_result`/`define_outcome`。

两种增量开关在**历史查询**里的行为不同（易踩坑）：开启旧版增量流式的 Session，其已产生的旧版增量事件**会**出现在 Event 历史中；而通过 `event_deltas[]` 订阅得到的流式增量事件**不会**出现在历史查询结果中（只存在于 SSE 连接期间）。因此靠历史回放重建 UI 时，新接入只能拿到 buffered 整条消息。

Session 含 Thread 子结构（前缀 `sthr_`，`role`=`coordinator`/`child`，`parent_thread_id` 关联父 Thread，`created_by_tool_use_id` 标识创建 child 的 tool use）。Thread 响应不暴露 CAS Agent ID / Agent / Version。Forward Session 相比 Managed 模式 [[session]] 的差异：多了 `identity_id`（归属终端用户）、`template`（摘要替代 `agent_id`）、`source_type`（来源追踪）、`usage.total_credits`（Credit 消耗）。

List 查询（`GET /forward/sessions`）：`identity_ids`、`template_id`、`source_type`、`created_at[gt/gte/lt/lte]`、`updated_at[gt/gte/lt/lte]`、`limit`、`after_id`/`before_id`（互斥）、`order`（`desc`/`asc`，默认 `desc`）、`include_archived`。**不支持按 `status` 筛选**。

### Forward Session 动作端点

| 端点 | 方法 | 说明 |
|------|------|------|
| `/forward/sessions/{id}/events` | POST | 写入输入事件（`user.message`/`interrupt`/`tool_confirmation`/`tool_result`/`custom_tool_result`/`define_outcome`）；返回已写入 Event 数组；409 `turn_already_running` 防并发 |
| `/forward/sessions/{id}/events` | GET | 查询 Event 历史（见下方专节）：`limit`（默认 20，最大 100）、`after_id`/`before_id`、`order`（`asc`/`desc`，**默认 `asc`**）、`type`（逗号分隔）/`types[]`、`include_tool_calls`/`include_thinking`（默认均 true） |
| `/forward/sessions/{id}/events/stream` | GET SSE | 订阅事件流；`event_deltas[]` 指定流式增量类型；`Last-Event-ID` 断点续订；`include_tool_calls`/`include_thinking` 过滤（默认均 true）；服务端不保证长连接，客户端须自行重连 |
| `/forward/sessions/{id}/cancel` | POST | 取消当前 Turn；返回 `{status:"canceling"}`（202）或 200（无运行中 Turn）；幂等 |
| `/forward/sessions/{id}/resources` | POST | 追加文件资源（`type:"file"` + `file_id` + 可选 `mount_path`）；资源 ID 前缀 `sesr_`；默认挂载到 `/data/workspace/<文件名>`；409 `resource_conflict`（路径冲突或文件已挂载）；仅支持 file 类型 |
| `/forward/sessions/{id}/threads` | GET | 列出 Thread（升序，`limit`/`after_id`/`before_id`；**不支持** `order`/`statuses`/`include_archived`，传入返回 400） |

**send-events vs stream-events 与 Managed 侧差异**：Forward send/stream-events 使用同一 `/forward/sessions/` 前缀（区别于 Managed 侧 `/cloud/sessions/`），Event 结构相同，过滤逻辑（`include_tool_calls`/`include_thinking`）在 Forward 侧也受 `channel_config.response_options` 影响（IM 回复层面的过滤），而 Managed 侧无此额外过滤层。`span.model_request_end` 模型用量事件在两侧均有，但仅 Forward Session 对应的 `usage.total_credits` 在 Session 对象上单独暴露。

### Forward Session Event 历史与公开字段投影

`GET /forward/sessions/{session_id}/events` 返回 `data[]` + `first_id` + `last_id` + `has_more`（**无 `next_page`**，翻页靠 `last_id` 拼 `after_id`）。错误码：400 `invalid_event_cursor`（游标不属于当前 Session）、400 `invalid_pagination`（分页参数不合法）、404 `session_not_found`、401 `authentication_required`。

Event envelope 四个通用字段：`id`、`type`、`session_id`、`processed_at`（**部分事件可能没有 `processed_at`**）。按类型的 payload 字段（摘取易踩坑者，完整事件模型见 [[event]]）：

| Event 类型 | payload 字段 |
|---|---|
| `user.message` | `content`、`file_attachments` |
| `user.interrupt` | `reason` |
| `user.tool_confirmation` | `tool_use_id`、`result`、`deny_message` |
| `user.tool_result` / `agent.tool_result` | `tool_use_id`、`content`、`is_error` |
| `user.custom_tool_result` | `custom_tool_use_id`、`content`、`is_error` |
| `user.define_outcome` | `description`、`rubric`、`outcome_id`、`max_iterations` |
| `agent.thinking` | `thinking`、`text` |
| `agent.tool_use` | `name`、`input`、`evaluated_permission` |
| `agent.mcp_tool_use` | `mcp_server_name`、`name`、`input`、`evaluated_permission` |
| `agent.mcp_tool_result` | `mcp_tool_use_id`、`content`、`is_error` |
| `agent.artifact_delivered` | `file_id`、`original_filename`、`size`、`content_type` |
| `session.status_idle` | `stop_reason`（`status_running`/`status_terminated` 无 payload） |
| `session.thread_created` / `_status_running` / `_status_rescheduled` / `_status_terminated` | `session_thread_id` |
| `session.thread_status_idle` | `session_thread_id`、`stop_reason` |
| `session.updated` | `agent`、`metadata`、`title` |
| `session.error` | `error` |
| `span.model_request_end` | `is_error`、`model_request_start_id`、`model_usage` |
| 未知类型 | 仅 envelope，**不会导致请求失败** |

**公开字段投影**：Forward 默认过滤运行时私有字段 —— agent ID、environment ID、resources、vaults、worker、trace 以及 raw/debug/internal 字段。这与上文「Thread 响应不暴露 CAS Agent ID」是同一机制；因此靠 Forward 事件流无法反推底层 Managed 资源 ID。

> 两处字段命名不一致，客户端容易踩坑：`agent.artifact_delivered` 用 **`size`/`content_type`**，而 [[file]] 对象用 **`size_bytes`/`mime_type`** —— 同一个文件在事件里和在 File API 里是两套字段名。另：`session.updated` 的 payload 列了 `agent`，与「过滤 agent ID」的说明存在张力，推测它是裁剪后的 Template 摘要而非 CAS Agent 对象 `[inferred]`。

### Forward Session Thread 端点

Thread 前缀 `sthr_`、`type:"session_thread"`，四个端点均挂在 `/forward/sessions/{session_id}/threads/{thread_id}` 下：

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `.../threads/{tid}` | 获取单个 Thread。**可读取已归档 Thread，是判断 Thread 最终状态的权威来源** —— lifecycle Event 只用于通知与恢复，不得作为归档结果的唯一依据 |
| GET | `.../threads/{tid}/events` | Thread 公开 Event 历史。仅 `limit`（1–100，默认 20）+ `after_id`/`before_id`（**不能同时传**）；顺序**固定升序** |
| GET | `.../threads/{tid}/stream` | SSE 订阅单 Thread 事件。路径是 `/stream`（**没有** `/events/` 段）；无查询参数；可选 `Accept: text/event-stream`（省略仍可建连）与 `Last-Event-ID` |
| POST | `.../threads/{tid}/archive` | 归档 **`role=child` 且 `status=idle`** 的 Thread；**请求体为空**；可选 `Idempotency-Key`；协调器主 Thread 不可归档 |

**Thread 对象（Forward 投影）**：`id`、`type`、`session_id`、`parent_thread_id`、`template_id`、`name`、`role`（`coordinator`/`child`）、`status`、`stop_reason`（如 `{"type":"end_turn"}`）、`created_by_tool_use_id`、`archived_at`、`created_at`、`updated_at`。

归档成功后：`status:"archived"`、`stop_reason:{"type":"archive"}`、`archived_at` 非空。**对已归档 Thread 重复归档仍返回 200 + 当前对象**（幂等）。

#### 与 Managed 线程端点的差异

| 点 | Managed（`/cloud/...`，见 [[managed-agents-threading]]） | Forward（`/forward/...`） |
|---|---|---|
| Thread 对象字段 | schema 声明**已移除** `name`/`role`/`stop_reason`/`created_by_tool_use_id`/`agent_id`/`agent_version`/`usage`，只能从事件流推导 | 响应**仍带** `name`/`role`/`stop_reason`/`created_by_tool_use_id`，并用 `template_id` 替代 CAS `agent`/`agent_id`/`agent_version` |
| `stats` | 字段存在但**恒为 `null`** | 响应中**没有** `stats` 字段 |
| 归档后 `status` | `terminated` | **`archived`**（Forward 独有取值，伴 `stop_reason.type="archive"`） |
| 归档 409 | 统一 `invalid_request_error` + 同一文案 `"Version or state conflict."`，三种原因**不可区分** | `conflict_error` 且 **code 可区分**：`coordinator_thread_not_archivable`（误归档协调器）vs `thread_not_idle`（child 非 idle） |
| Thread 事件分页 | `limit`/`page`/`before_id`/`after_id` | `limit`/`after_id`/`before_id`，**无 `page`**；两个游标同传 → 400 `invalid_pagination`；`limit` 非 1–100 整数 → 400 `invalid_limit` |
| 不支持的 selector | Thread 级不支持 `order`/`types`/`event_deltas[]` | 同样不支持 `order`/`type`/`types`/`types[]`/`include_tool_calls`/`include_thinking`/`event_deltas[]`，且**即使传空值也返回 400 `invalid_request`**；stream 侧还会因此**不建立下游流** |
| 坏游标 | Thread 流一律 400（含「不属于该 thread」）；Session 流对「事件不存在」返 404 | **按原因分流**：游标属于其他 Session/Thread → **404 `thread_not_found`**；确属当前 Thread 但非法 → **400 `invalid_event_cursor`** |
| 运行时不可用 | 未记载 | 4 个端点均可返 **502 `api_error` / `runtime_unavailable`** |
| 404 区分方式 | 靠文案区分 Session / Session thread | 靠 code 区分：`session_not_found` vs `thread_not_found` |

> ⚠️ Forward 四个 Thread 端点上 404 的 **`type` 值不统一**：`session_not_found` 标 `not_found`，`thread_not_found` 标 `not_found_error`。4 页一致出现、不像单页笔误，但也可能是文档侧统一疑似 `[inferred]`。客户端**请按 `code` 分支，不要按 `type`**。

#### Thread 发现与恢复链路

Forward 明确给出了一整套不丢事件的接法（Managed 侧无同等描述）：

1. 父 Session stream 收到 `session.thread_created` 后，把**该 Event 的 ID** 当作 child Thread stream 的首个 `Last-Event-ID`，避开「发现 Thread → 建连」之间丢事件
2. 若从 `GET .../threads` 列表发现已活跃的 child Thread，先拉 Thread Event 历史，再用响应的 `last_id` 建 stream
3. 省略 `Last-Event-ID` → 从该 Thread 第一条 Event 开始回放：不会遗漏但会重复，**必须按 Event ID 幂等消费**
4. Thread 归档后**不能新建或恢复** child Thread stream，其完整 message/tool 历史也不再由 Thread Event 接口提供；只能从父 Session history/stream 恢复 lifecycle Event（`session.thread_created` 与四个 `_status_*`）+ 用获取 Thread 接口读最终状态
5. 服务端定期发 `: heartbeat` 注释行保活；不保证长连接存活，客户端必须自行重连。应消费全部 frame、**在本地做展示过滤**（因为 Thread 流不接受任何服务端过滤参数）

**归档幂等键语义（反直觉）**：相同 `Idempotency-Key` 会**回放已缓存的非 5xx 响应** —— 因此收到缓存的 `409 thread_not_idle` 后，即使 Thread 已变 idle，也**必须换新 key** 才能真正重试；而对含糊的 `502 runtime_unavailable` 应使用**相同 key** 重试。归档后请回读 `GET .../threads/{tid}` 确认终态，不要只依赖 `session.thread_status_terminated` 事件。

## Forward 专用资源接口（2026-08-15 新增）

Forward Mode 现提供**独立的** Environment / Skill / Vault / Credential / File 资源接口，位于 `/api/v1/forward/*`，**与 Managed Mode（`/api/v1/cloud/*`）的同名资源接口不共用**——在 Managed Mode 建的 Environment/Skill 不能直接给 Template 用，需在 Forward 侧重建。

| 资源 | 主要端点 | 要点 |
|------|---------|------|
| Environment | `POST/GET /forward/environments` | `config.type`=`cloud`(默认)/`self_hosted`；`packages` 支持 `apt`/`npm`/`pip`（字符串数组）；`setup_script` ≤64KB，`/bin/bash -lc`，超时 10min；metadata ≤15 key（key≤64 char，value≤512 char string）；`self_hosted` 仅允许 `type`+可选 `setup_script`；错误含 413/429 |
| Skill | `POST/GET /forward/skills` | `multipart/form-data`，`file` 解码后 **≤ 50 MiB**（超出返回 400）；`name`/`description` 为兼容字段不生效，最终从包内 `SKILL.md` 解析；可传 `icon_id`（Forward Resource icon）与 `metadata`（≤ 15 key）；list 支持 `name` 前缀搜索（不区分大小写）；响应含 `binding_info.agent_template_count` |
| Vault | `POST/GET /forward/vaults` | 创建体仅 `display_name`（**必填**）+ `metadata`（可选）——**不接受 `credentials`**，凭据走子资源接口；响应 `id` 前缀 `vault_`、`type` 固定 `vault`、`identity_id` 为 Forward 归属身份（非身份维度创建时为 `null`）；list 支持 `limit`（≤100）+ `before_id`/`after_id`（互斥）+ `name`（按 `display_name` 搜索）；认证仅标 `Bearer <PAT>` |
| Credential | `POST /forward/vaults/{id}/credentials`、`GET /forward/vaults/{id}/credentials` | 前缀 `vcred_`，`auth` 类型 `static_bearer`/`mcp_oauth`/`environment_variable`，密文字段（`token`/`access_token`/`secret_value`）仅写入不回显；注意与 Vault 区分——**Credential 的** `display_name` 是兼容字段、当前不持久化（固定空串），list 支持 `name` 按 `mcp_server_url` 搜索；语义同 [[vault]] |
| File | `POST /forward/files`、`GET /forward/files`、`GET /forward/files/{file_id}/content` | 上传 `multipart/form-data`、成功 **201 Created**；`file` 只接受文本类文件、内容 **≤ 200 MiB**（超限 400 而非 413）；可选 `name`（规范化后 1–255 bytes）与 `metadata`（JSON 字符串）；响应含 `identity_id` 与自动注入的 `metadata.created_by:"forward"`，示例中 `downloadable` 为 `false`；下载返回 JSON `{url, expires_at}` 预签名链接（非二进制、非 302）；list 支持 `name` 搜索与 `scope_id` 过滤（`scope_id` 与游标参数不可同时使用，游标在该模式下不生效） |
| Schedule Run | `GET /forward/schedule_runs` | **`identity_id` 必填**，可按 `schedule_id`、`status`（`pending`/`running`/`completed`/`failed`/`skipped`）、`trigger_type`（`schedule`/`manual`）、`has_error` 过滤 |

创建类接口普遍支持可选请求头 **`Idempotency-Key`**（相同 key 只能用于相同请求，不传则无本地幂等重放保护）；认证部分接口已标注接受 **PAT 或 SAT**（如 `POST /forward/environments`）。

> ⚠️ **[disputed]** 分页：[[api-conventions]] 记载请求参数含 `page`、响应含 `next_page`，但所有 Forward list 端点（sessions / schedules / channels / batches / identities / templates / environments / skills / files / credentials / schedule_runs）**仅使用 `after_id`/`before_id` 游标（互斥）+ `limit`，响应仅返回 `first_id`/`last_id`/`has_more`，不返回 `next_page`**。两套描述不矛盾——Forward 选择了 `after_id`/`before_id` 这一种兼容游标方式，未使用 `page`/`next_page`——但 `next_page` 缺失意味着调用方必须用 `last_id` 拼接 `after_id` 翻页。

### Forward Files vs Managed Files（同名 `/content`，契约不同）

Forward 的 File 接口与 Managed [[file]]（`/cloud/files`）是**两套独立资源**，字段与流程大体同构，硬差异集中在这几处：

| 点 | Managed `/cloud/files` | Forward `/forward/files` |
|---|---|---|
| 上传成功码 | 200 OK | **201 Created** |
| 大小上限 | multipart **请求体**约 **5 MB**（含表单开销） | `file` **内容** **200 MiB** |
| 超限错误码 | 400 `invalid_request_error`（非 413） | 400 `invalid_request_error`（非 413）—— 两侧一致 |
| `Idempotency-Key` | 上传页未记载 | 明确支持（可选；相同 key 只能用于相同请求） |
| 容量类错误 | 无 | **429 `rate_limit_error` = 上传容量不足**（配额语义，不是频率限流） |
| 下载错误码 | 403（`downloadable=false`）/ 404 / **409 非 `ready`** / **410 已 `deleted`** | 401 / 403 / 404 / 500·502·503；**未记载 409、410** |
| 归属字段 | 无 | `identity_id`（Forward 归属身份，非身份维度上传时 `null`） |

**相同的部分**（别误以为 Forward 是另一套流程）：同为 `multipart/form-data`（不是预签名直传）；表单字段同为 `file`（必填）/`name`/`metadata`；`name` 规范化后 1–255 bytes；下载端点 `GET .../{file_id}/content` **同样返回 JSON `{url, expires_at}` 预签名链接**，必须两步走（先解析 JSON 取 `url` 再 GET 该 URL），`curl -O` 一步拿到的只会是那串 JSON。

> ⚠️ **[disputed] 2026-08-15（Forward 能否上传二进制）**：`api/forward/files/upload.md` 的 `file` 字段说明写「**只接受文本类文件**」，与 Managed 侧「二进制文档 / 图片 / 音视频 / 压缩包会被拒绝」同向；但**同一页的示例请求**是 `-F "file=@report.pdf;type=application/pdf"`，示例响应也是 `filename:"report.pdf"` + `mime_type:"application/pdf"` —— 官方示例本身在传 PDF。两说并存：**以字段说明为准（文本类）**，200 MiB 这个上限更像是为大 JSONL / 大文本日志准备的而非为二进制；确需传 PDF 请先实测，不要直接照抄示例。Managed 侧无此自相矛盾。

## 资源移除语义：归档（软删）vs 删除（硬删）

Forward 的移除操作**分成两族且不可互换** —— 对只支持归档的资源发 `DELETE` 会直接失败。

> ✅ **[verified-by-api] 2026-08-15：归档 Template 的三个实测结论**
>
> **1. `DELETE /forward/templates/{id}` 返 405 Method Not Allowed**（不是 404 也不是 400），
> 而官网确实没有 `forward/templates/delete` 页（探测返 404）—— 文档与实现一致。
>
> **2. 归档后 `status` 变 `archived`，但响应中无 `archived_at` 字段**（与下表一致）；
> `GET /forward/templates/{id}` 仍返 200。
>
> **3. ❗ 用归档 Template 建新 Session 返 404，而不是 409**（带对照组验证）：
>
> ```
> POST /forward/sessions {"template_id":"<已归档>","identity_id":"idn_..."}
> → 404 not_found_error  "template not found"
>
> POST /forward/sessions {"template_id":"<活跃>",  "identity_id":"idn_..."}  ← 同一 identity
> → 200  status=idle
> ```
>
> 对照组证明拒绝确实源于归档而非其它校验。**工程后果**：报错文案是“template not found”，
> 接入方会误以为 Template ID 写错或被删，而不会想到是被归档 —— 排查时应先用
> `GET /forward/templates?status=archived` 确认。
>
> **4. ❗ 归档 Template 会连带弄坏它名下已有 Session 的单条 GET**：
> 归档后 `GET /forward/sessions/{sid}` 返 **404 `{"code":"template_not_found"}`**，
> 但该 Session **仍出现在列表端点里**（`status: idle`）。
> 官文称归档「不会修改已经存在的 Session」—— 严格讲没错（对象未变），
> **但它们从此读不出来了**。而 `POST /forward/sessions/{sid}/archive` 依然返 200 ——
> 可见 404 只出在 GET 处理器的 template 解析环节，是**处理器级不一致**。
> → 归档 Template 前应先确认其名下无需要继续读取的 Session。

| 资源 | 移除方式 | 端点 | 归档/删除标记 | 移除后能否 GET | 能否恢复 |
|------|---------|------|--------------|--------------|---------|
| Template | **仅归档** | `POST /forward/templates/{id}/archive` | `status:"archived"` | ✅ 官文明示「归档后仍可通过详情接口查询」 | ❌ 无 unarchive 端点 |
| Forward Session | **仅归档** | `POST /forward/sessions/{id}/archive` | `archived_at` 非空（`status` **不变**） | ✅ list 需 `include_archived=true` | ❌ 官文明示「当前不提供恢复接口」 |
| Schedule | **仅归档** | `POST /forward/schedules/{id}/archive` | `archived_at` 非空（`status` **不变**） | ✅ 官文明示「归档 Schedule 仍可通过 ID 查询」 | ❌ 官文明示「归档是生命周期终态」 |
| Session Thread | 仅归档 | `POST .../threads/{tid}/archive` | `status:"archived"` **且** `archived_at` 非空 | ✅（判断终态的权威来源） | ❌ |
| Identity | **硬删** | `DELETE /forward/identities/{id}` | `{id, deleted:true}` | 未记载 | ❌ |
| Channel | **硬删** | `DELETE /forward/channels/{id}` | `{id, deleted:true}` | — | ❌ 官文明示「不可恢复」 |
| Environment / Skill / Vault / File | **硬删（带引用检查）** | `DELETE /forward/{res}/{id}` | `{id, type:"<res>_deleted", deleted:true}` | — | ❌ |
| Credential | 硬删 | `DELETE /forward/vaults/{id}/credentials/{cid}` | `type:"vault_credential_deleted"` | — | ❌ |

> ⚠️ **Template / Session / Schedule 没有 DELETE，只有 archive**；反过来 Identity / Channel / Environment / Skill / Vault / Credential / File **只有 DELETE，没有 archive**。官网也**不存在** `forward/templates/delete` 文档页。

还有第三族：[[forward-batch]] **两者都没有** —— Batch 只有 `cancel`（且仅对非终态有意义），进入终态后记录永久留在列表里，只能靠 `status` 过滤 `[inferred]`（从 Batch 端点集缺失推得，官文未正面说明）。Channel Pairing 则相反：`DELETE /forward/channel_pairings/{id}` 即使对象已不存在也返 `deleted:true`，是 Forward 里**唯一幂等的 DELETE**（Channel 自身的 DELETE 不存在则返 404）。

**这条分野的规律** `[inferred]`：**挂着不可变历史记录的对象只能归档**（Template 关联历史 Session 与配置记录、Session 关联事件与审计、Schedule 关联 Schedule Run），**纯配置/资源型对象可以硬删**（Environment/Skill/Vault/Credential/File/Channel）。三份 archive 页都专门声明「归档不会删除历史 X」，正是这个取舍的痕迹。Identity 是刻意的例外：**本体硬删但不级联历史** —— 官文明确「已产生的历史 Session、事件和审计记录不受该操作影响」，删除后仅失去「继续创建 Session」的能力。

> 📌 **官文未答的两点（不要猜）**：`templates/archive.md` 只说明「归档后默认不出现在 active 列表」「不删除历史 Session 或配置记录」「归档后不允许更新」，**没有**说明归档 Template 能否被**新** Session 引用，也没说**正在运行**的 Session 会否被中断。旁证 `[inferred]`：Session 内嵌的 `template` 摘要带只读 `version`，且 update 页明确「更新 Session 默认配置不会修改已经存在的 Session」—— 说明 Session 绑定的是创建时的 Template 快照，故归档**大概率不影响在跑的 Session**；但「新建 Session 是否被拒」必须实测。

### 判断「是否已归档」没有统一字段（易踩坑）

四类可归档对象用了**三种**表达方式：

| 对象 | `status` 变化 | `archived_at` |
|------|--------------|--------------|
| Template | → `"archived"` | 响应示例中**无此字段** |
| Forward Session | **不变**（归档示例中仍是 `idle`） | 非空 |
| Schedule | **不变** —— 官文明示「`status` 只表达 `active` 或 `paused`；归档状态通过 `archived_at` 表达」 | 非空 |
| Thread | → `"archived"`（+ `stop_reason.type="archive"`） | 非空 |

因此**不能写一个通用的 `isArchived(obj)`**：Template 看 `status`，Session/Schedule 看 `archived_at`，Thread 两者都变。

### 重复归档：只有 Thread 是幂等的

| 端点 | 对已归档对象重复调用 |
|------|-------------------|
| Thread archive | **200 + 当前对象**（幂等） |
| Template archive | **409** `conflict_error`（无 code，文案「当前状态不允许归档」） |
| Session archive | **409** `conflict_error` + code `session_archived` |
| Schedule archive | **409** 但 `type` 是 **`invalid_request_error`**（不是 `conflict_error`）+ code `schedule_archived` |

Schedule 在 409 上用 `invalid_request_error` 与另外两个不一致（其 update 端点同样如此）：**请按 `code` 分支而不是按 `type`** —— 与上文 Thread 端点 404 `type` 不统一属同一类问题。

### 硬删前的引用检查与 409

Environment / Skill / Vault / File 四者的 delete 页统一写「**删除前会执行 Template 引用检查**。无引用时删除；删除后不再出现在默认列表中」，仍被引用时归入 **409 `conflict_error`** —— 该 409 同时覆盖「幂等键冲突」与「创建恢复需要人工介入」，**靠 HTTP 码无法区分是不是被引用**。

可先读计数再删：Skill 的 get/update 响应带 **`binding_info.agent_template_count`**，为 `0` 才可安全删除；Environment / Vault / File **无同等计数字段**，只能试删后看 409。

Channel 不做引用检查，但给了替代品：**临时停止处理消息请用 `POST /forward/channels/{id}` 设 `enabled=false`**，而不是删除重建（删除会连带丢掉扫码绑定）。Identity 同理有 `disable`（停用）与 `clear`（归档其配置/Schedule/Session/资源绑定但保留本体）两级软手段，`DELETE` 应是最后手段。

> 📌 文档疑点：`vaults/delete.md` 的错误码表里出现 **501 `feature_not_available`「当前尚未开放的 Vault 字段更新能力」** —— delete 请求没有可更新字段，这行几乎确定是从 Vault update 页复制过来的残留 `[inferred]`。

## 可变字段集：update 允许改什么、锁死什么

Forward 的 update 端点**一律是 `POST /forward/{res}/{id}`（不是 PATCH）**，唯一例外是 Skill 用 **`PUT`**。

| 资源 | 方法 | 可改字段 | 锁死字段 |
|------|------|---------|---------|
| Template | POST | `name`·`description`·`model`·`system`·`tools`·`mcp_servers`·`skills`·`multiagent`·`environment_id`·`vaults`·`files`·`github_repositories`·`environment_variables`·`metadata` | `id`·`type`·`created_at`；`status` 只能经 archive 改变；**归档后整个对象不可更新** |
| Identity | POST | `external_id`·`name`·`enabled`·`metadata` | `id`·`identity_type`·时间戳；admin Identity 只读（409 `ADMIN_IDENTITY_READ_ONLY`） |
| Forward Session | POST | **仅** `title`·`metadata`·`config.environment_variables` | `template`·`identity_id`·`source_type`·`status`·`stats`·`usage`·`incremental_streaming_enabled`；**`resources` 不可改**（追加走 `POST .../resources`）；归档后 409 `session_archived` |
| Schedule | POST | `name`·`description`·`template_id`·`initial_events`·`execution`·`trigger_policy`·`environment_id`·`sinks`·`metadata` | **`identity_id` 不在请求体中**；`status` 经 pause/unpause 改；`archived_at`；`trigger_policy.upcoming_runs_at`/`last_run_at` 为响应字段；归档后 409 |
| Channel | POST | `name`·`enabled`·`channel_config.credentials`（凭据轮换）·`channel_config.response_options`；**`fixed` 模式下**还可改 `identity_id`·`template_id` | `identity_resolution.mode`·`id`·`type`·`channel_type`；`binding_status` 由系统维护；**`pairing` 模式不允许**改 `identity_id`/`template_id` |
| Skill | **PUT** | `name`·`description`·`content`(+`content_encoding`)·`metadata`·`icon_id`（可传 `null` 清空） | `id`·`type`·`source`·`display_title`（从包内 `SKILL.md` 解析）·`binding_info` |
| Environment | POST | `name`·`description`·`config`·`metadata` | `id`·`type`·`identity_id` |

### 数组整体替换 vs 对象合并

数组/资源 map 型字段（`tools`·`mcp_servers`·`skills`·`initial_events`·`vaults`·`files`·`github_repositories`）**传入即整体替换**，不是逐项合并 —— 想加一个工具集必须把原有的一并回传。反过来 `Schedule.execution` 与 Template/Identity/Environment 的 `metadata` 是**合并**语义。

**Skill 的 `metadata` 是替换**（「会替换当前 metadata」），与 Template/Identity/Environment 的合并语义相反 —— 同一个字段名在 Forward 内有两种语义。

### 三种不同的「清空」写法（最容易写错的地方）

| 语义 | Template | Schedule | Identity | Forward Session |
|------|---------|---------|---------|--------|
| `metadata` 删单个 key | 合并更新（未记载删除写法） | value 传 **`null`** | value 传 **空字符串** | 合并更新（未记载删除写法） |
| 整体清空某字段 | `null` 清空 `multiagent`/`vaults`/`files`/`environment_variables`；`environment_id` 接受 `null` **或空字符串**；`github_repositories` 接受 `null` **或 `{}`** | `sinks` 接受 `null` **或 `[]`**；`trigger_policy: null` = 改为 `manual` | — | `config.environment_variables: {}` 清空；`config` 或该字段传 **`null` 非法**（400 `invalid_request_body`） |

> ⚠️ `execution.max_attempts` 的陷阱：省略 `execution`、传 `null`、传 `{}`、传不含该键的局部对象，**都保留原值**；而显式传 `execution.max_attempts: null` 会被当作**参数类型错误**，不表示删除或恢复默认值。

### Template 的 `environment_id`：创建必填，却可事后清空

`templates/update.md` 明确 `environment_id` 可改，且「`null` 或空字符串表示清空」。结合 create 页把它列为必填，意味着 Template 可以进入一种**无法由 create 直达的「无 environment_id」状态**。若编排依赖该字段非空，update 之后请回读 `GET /forward/templates/{id}` 确认。

### 更新时同样要带 Beta Header

`tools` 含 `browser_toolset_20260714` 时，**update 请求也必须带 `X-Qoder-Beta: browser-use-2026-07-14`**，否则 400。容易在「创建时带了、更新时忘了」处翻车；又因 `tools` 是整体替换，忘记回传该工具集会**静默丢掉**浏览器能力。

### Forward 没有 OCC

Forward 全部 update / archive / delete 端点**都不使用** `version` 或 `If-Match` —— 与 Managed [[agent]] 的整数 `version`、Memory 的 `content_sha256` 不同，Forward 是**后写覆盖**，并发修改不会 409（对照见 [[occ-versioning]]）。唯一出现的 `version` 是 Forward Session 内嵌 `template` 摘要里的只读快照版本号。

替代的重试保护是可选的 `Idempotency-Key`，但**覆盖面不全**：Template/Identity/Session/Schedule/Channel 的 update 与三个 archive 端点都支持；而**所有 DELETE 端点以及 Skill 的 `PUT`** 均未记载该头，重试删除只能靠「404/已删也视为成功」自行兜底。

### get 端点的独有增量

多数 Forward `get` 端点只是「返回该对象」，但有几处只有它们才记载：

- **`GET /forward/skills/{id}?include_content=true`** —— 唯一能取回 Skill 包体的方式，额外返回 `content` 与 `content_encoding`（如 `base64`）；默认不返回。
- **`GET /forward/sessions/{id}`**：Forward 先校验账号与 Template 归属再读运行时事实；**运行时 Session 不存在时也统一返回 404 `session_not_found`**，不暴露运行时缺失。
- **`GET /forward/identities/{id}`**：返回 `identity_type`（普通 Identity 为 `normal`，与 admin Identity 的 `admin` 相对）；**已停用的 Identity 仍可查询**。
- **`GET /forward/files/{id}`**：含 `downloadable` 与 `scope`（示例为 `null`）。
- **`GET /forward/vaults/{id}/credentials/{cid}`**：`auth` 以**脱敏**形式返回；敏感校验消息会被替换为统一脱敏文案，但 HTTP 码与 `type` 不变。

## Usage（用量）

两个端点均需 `start_time`/`end_time`（Unix 毫秒时间戳，时间跨度 **≤31 天**，`end_time` 不包含，须大于 `start_time`）。

| 端点 | 维度 | 响应类型 | 额外字段 |
|------|------|------|------|
| `GET /forward/usage/identities` | 按 Identity | `identity_usage.list` | `session_count`/`duration_seconds`/`credits`/`session_ids`（session ID 列表）；可按 `identity_id(s)`/`template_id(s)` 过滤 |
| `GET /forward/usage/templates` | 按 Template | `template_usage.list` | `active_identities`（去重 Identity 数）/`session_count`/`duration_seconds`/`credits`；可按 `template_id(s)`/`identity_id(s)` 过滤 |

`credits` 保留两位小数；Credit 查询不可用时为 `null`。两个接口均支持多值过滤（逗号分隔或重复参数）。与 [[ca-billing]] 的关系：`credits` 字段是 session 维度汇总，ca-billing 提供账单级汇总，粒度不同（见 [[ca-billing]] 了解完整计费模型）。

## 交叉引用

- [[forward-channel]] — 外部 IM 渠道接入（钉钉/飞书/企微/微信）
- [[forward-schedule]] — 定时触发 Template 执行
- [[forward-batch]] — JSONL 异步批量任务（输入文件走 `POST /forward/files`）
- [[nl-schedule-management]] — 会话内用自然语言管理 Forward Schedule
- [[file]] — 对照：Managed `/cloud/files` 与 Forward `/forward/files` 是两套独立文件资源，上限与错误码不同
- [[event]] — Event 类型与 payload 字段的完整模型
- [[sse-event-stream]] — SSE 重连契约、Thread 流 vs Session 流的坏游标行为
- [[tools]] — 工具配置详解（`enabled_tools`/`disallowed_tools`/`permission_policy`/内置工具名）
- [[agent]] / [[session]] — Managed Mode 的底层实体（Forward 是其上层封装）
- [[managed-agents-threading]] — Template 的 `multiagent` 复用协调器模型；Thread 端点差异对照
- [[api-conventions]] — 认证、错误、ID 前缀（`tmpl_`/`idn_`/`cfg_`/`sched_`/`channel_`/`qr_`）
- [[occ-versioning]] — 对照：Managed 用 `version`/`content_sha256` 做 OCC，而 Forward 全无 OCC（后写覆盖）

## 来源

- raw/cloud-agents/api/forward/overview.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/templates/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/templates/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/identities/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/identities/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/identities/upsert-config.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/sessions/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/sessions/data-structure.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/sessions/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/environments/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/environments/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/skills/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/skills/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/credentials/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/credentials/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/vaults/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/vaults/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/files/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/identities/effective.md [official-docs] 2026-08-15（编译规则、三个 hash、`type:effective_spec`、DSL vs 编译结果区分）
- raw/cloud-agents/api/forward/identities/get-config.md [official-docs] 2026-08-15（存储的 DSL 与编译结果的区分）
- raw/cloud-agents/api/forward/identities/list-configs.md [official-docs] 2026-08-15（同一 Identity+Template 最多一条 active Config、游标基于 Config ID）
- raw/cloud-agents/api/forward/identities/list-agents.md [official-docs] 2026-08-15（Template 使用统计、无分页）
- raw/cloud-agents/api/forward/identities/enable.md [official-docs] 2026-08-15（启用动作、admin 只读 409）
- raw/cloud-agents/api/forward/identities/disable.md [official-docs] 2026-08-15（停用动作、admin 只读 409）
- raw/cloud-agents/api/forward/identities/clear.md [official-docs] 2026-08-15（清理语义、摘要字段、运行中 Run 阻止清理）
- raw/cloud-agents/api/forward/identities/ensure-admin.md [official-docs] 2026-08-15（管理员 Identity 幂等创建、identity_type:admin）
- raw/cloud-agents/api/forward/identities/stats.md [official-docs] 2026-08-15（active_identities 7天、total_agents 实为 Template 数）
- raw/cloud-agents/api/forward/sessions/send-events.md [official-docs] 2026-08-15（可写入事件类型、409 turn_already_running）
- raw/cloud-agents/api/forward/sessions/stream-events.md [official-docs] 2026-08-15（SSE、event_deltas[]、Last-Event-ID 断点续订、重连策略）
- raw/cloud-agents/api/forward/sessions/cancel.md [official-docs] 2026-08-15（取消 Turn、200 vs 202 语义）
- raw/cloud-agents/api/forward/sessions/add-resource.md [official-docs] 2026-08-15（追加文件资源、sesr_ 前缀、409 resource_conflict）
- raw/cloud-agents/api/forward/sessions/list-threads.md [official-docs] 2026-08-15（Thread 升序、不支持 order/statuses/include_archived）
- raw/cloud-agents/api/forward/usage/list-identity-usage.md [official-docs] 2026-08-15（Unix 毫秒 ts、31天限、session_ids 字段）
- raw/cloud-agents/api/forward/usage/list-template-usage.md [official-docs] 2026-08-15（active_identities 去重、credits null 可能）
- raw/cloud-agents/api/forward/templates/clone.md [official-docs] 2026-08-15（克隆 200 OK、默认命名 `<源名称> Copy <随机短 ID>`、不复制 Identity Config、409 名称冲突）
- raw/cloud-agents/api/forward/files/upload.md [official-docs] 2026-08-15（201 Created、200 MiB 上限且超限回 400、429 上传容量不足、identity_id、PDF 示例与「仅文本类」的自相矛盾）
- raw/cloud-agents/api/forward/files/download.md [official-docs] 2026-08-15（同样返回 JSON 预签名 `{url, expires_at}`、未记载 409/410）
- raw/cloud-agents/api/forward/sessions/list-events.md [official-docs] 2026-08-15（order 默认 asc、按类型 payload 字段表、旧版增量入历史而 event_deltas 不入、运行时私有字段过滤）
- raw/cloud-agents/api/forward/sessions/get-thread.md [official-docs] 2026-08-15（Thread 对象仍带 name/role/stop_reason/template_id、可读已归档 Thread 为权威来源、502 runtime_unavailable）
- raw/cloud-agents/api/forward/sessions/list-thread-events.md [official-docs] 2026-08-15（仅 limit+单游标、固定升序、不支持的 selector 传空值也 400、invalid_limit）
- raw/cloud-agents/api/forward/sessions/stream-thread-events.md [official-docs] 2026-08-15（`/stream` 路径、坏游标 404 vs 400 分流、heartbeat、Thread 发现与恢复链路）
- raw/cloud-agents/api/forward/sessions/archive-thread.md [official-docs] 2026-08-15（status:archived、409 双 code 可区分、幂等键回放缓存响应的重试策略）
- raw/cloud-agents/api/forward/templates/update.md [official-docs] 2026-08-15（POST 而非 PATCH、可改/锁死字段、null 与 `{}` 清空语义、environment_id 可清空、归档后不可更新、update 也需 X-Qoder-Beta）
- raw/cloud-agents/api/forward/templates/archive.md [official-docs] 2026-08-15（唯一移除路径、status→archived、409 不允许归档、不删历史 Session）
- raw/cloud-agents/api/forward/templates/get.md [official-docs] 2026-08-15（归档后仍可查询、authorization_token 始终省略）
- raw/cloud-agents/api/forward/identities/update.md [official-docs] 2026-08-15（可改 external_id/name/enabled/metadata、metadata 空字符串删 key、enabled=false 阻断新操作）
- raw/cloud-agents/api/forward/identities/delete.md [official-docs] 2026-08-15（硬删、{id,deleted:true}、不级联历史 Session/事件/审计、409 状态不允许删除）
- raw/cloud-agents/api/forward/identities/get.md [official-docs] 2026-08-15（identity_type:normal、已停用仍可查询）
- raw/cloud-agents/api/forward/sessions/update.md [official-docs] 2026-08-15（仅 title/metadata/config.environment_variables 可改、config null 非法、resources 不可改）
- raw/cloud-agents/api/forward/sessions/archive.md [official-docs] 2026-08-15（archived_at 非空而 status 不变、无恢复接口、include_archived=true）
- raw/cloud-agents/api/forward/sessions/get.md [official-docs] 2026-08-15（运行时缺失也统一返 404 session_not_found）
- raw/cloud-agents/api/forward/skills/update.md [official-docs] 2026-08-15（全套唯一的 PUT、metadata 为替换语义、content 解码后 50 MiB、icon_id 可置 null）
- raw/cloud-agents/api/forward/skills/delete.md [official-docs] 2026-08-15（Template 引用检查、type:skill_deleted、409 仍被引用）
- raw/cloud-agents/api/forward/skills/get.md [official-docs] 2026-08-15（include_content=true 返回 content/content_encoding、binding_info.agent_template_count）
- raw/cloud-agents/api/forward/environments/update.md [official-docs] 2026-08-15（POST、metadata 合并、显式 null 返 400）
- raw/cloud-agents/api/forward/environments/delete.md [official-docs] 2026-08-15（引用检查、type:environment_deleted）
- raw/cloud-agents/api/forward/environments/get.md [official-docs] 2026-08-15（无增量，仅证实对象形状）
- raw/cloud-agents/api/forward/vaults/delete.md [official-docs] 2026-08-15（引用检查、type:vault_deleted、错误表残留 501 feature_not_available）
- raw/cloud-agents/api/forward/vaults/get.md [official-docs] 2026-08-15（无增量，仅证实对象形状）
- raw/cloud-agents/api/forward/credentials/delete.md [official-docs] 2026-08-15（子资源路径、type:vault_credential_deleted、先验 Vault 归属）
- raw/cloud-agents/api/forward/credentials/get.md [official-docs] 2026-08-15（auth 脱敏返回、脱敏文案不改 HTTP 码与 type）
- raw/cloud-agents/api/forward/files/delete.md [official-docs] 2026-08-15（引用检查、type:file_deleted、409 仍被引用）
- raw/cloud-agents/api/forward/files/get.md [official-docs] 2026-08-15（downloadable 与 scope 字段）
- raw/cloud-agents/api/forward/channels/delete.md [official-docs] 2026-08-15（硬删不做引用检查、临时停用应用 enabled=false、不存在返 404 不幂等）
- raw/cloud-agents/api/forward/channels/update.md [official-docs] 2026-08-15（可变/锁死字段、mode 不可改、pairing 模式不允许改绑）
- raw/cloud-agents/api/forward/channels/unpair-channel.md [official-docs] 2026-08-15（Forward 唯一幂等的 DELETE：对象不存在仍返 deleted:true）
- raw/cloud-agents/api/forward/batches/get.md [official-docs] 2026-08-15（Batch 端点集无 delete/archive，仅 cancel）
