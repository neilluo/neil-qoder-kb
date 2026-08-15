# Deployment（定时/手动调度）

> 将一个 [[agent]] 绑定到 cron 调度（或纯手动触发）、一个 [[environment]] 和一组初始事件，按计划自动创建 [[session]] 执行任务。

## 概述

**Deployment** 是把 Agent「排班上岗」的资源：配置一次，即可按 cron 周期自动运行，或手动即时触发。每次触发生成一个 **Deployment Run**，Run 会创建一个新的 Session 并注入 `initial_events` 与 Deployment 级环境变量。

- **Deployment ID 前缀**：`dep_`（`type: "deployment"`）；**Run ID 前缀**：`drun_`（`type: "deployment_run"`）
- 创建后状态即为 `active`；配置了 `schedule` 会立即按计划执行
- 对齐 Anthropic CMA `POST /v1/deployments` 规范（Qoder 扩展：`agent` 接受字符串/对象两种形态、`environment_variables` 扩展字段、`schedule.upcoming_runs_at`）

> ⚠️ 命名区分：本页描述的是 Cloud Agents 的 **Deployment API 实体**（定时调度），生产上线的通用建议见 [[production-checklist]]。

### 与 Forward Schedule / 自然语言定时任务的关系

平台上存在**两套互不相干的定时体系**，不要混用：

| | Deployment（本页） | Forward Schedule |
|------|------|------|
| 网关前缀 | `/api/v1/cloud/deployments` | `/api/v1/forward/schedules` |
| 绑定对象 | **Agent** + Environment | **Template** + Identity |
| 触发类型 | 仅 `cron`（或纯手动） | `cron` / `once` / `interval` / `manual` |
| 创建途径 | 仅 HTTP API | HTTP API **或会话内自然语言**（见 [[nl-schedule-management]]） |
| Run 对象 | `drun_` | `srun_` |

终端用户的「每天 9 点帮我……」这类自然语言请求**不会**生成 Deployment，而是生成 Forward Schedule。Deployment 仍只能由开发者通过 API 创建。

## Deployment 对象字段

| 字段 | 类型 | 必选 | 说明 |
|------|------|------|------|
| `id` / `type` | string | — | `dep_` 前缀 / `"deployment"` |
| `name` | string | 是 | 名称，≤256 字符 |
| `description` | string\|null | 否 | 描述 |
| `agent` | string\|object | 是 | `"agent_xxx"`（最新版）或 `{id,type:"agent",version}`（锁版本） |
| `environment_id` | string | 是 | `env_` 前缀 |
| `schedule` | object\|null | 否 | Cron 调度；不传为纯手动（响应 `null`） |
| `initial_events` | array | 是 | 每次运行发送的事件，**1–50 个**；允许 `user.message`/`user.define_outcome`/`system.message` |
| `resources` | array | 否 | 附加到每次 session 的资源（`github_repository`/`file`/`memory_store`），默认 `[]` |
| `vault_ids` | array | 否 | 注入凭据的 Vault ID，默认 `[]`，最多 **50** 个 |
| `metadata` | object | 否 | 字符串键值，最多 16 key（key≤64 / value≤512） |
| `environment_variables` | string | 否 | 注入 Session 的 `KEY=VALUE`（`;` 或换行分隔）；**Self-hosted 环境不支持** |
| `status` | string | — | `active` / `paused` |
| `paused_reason` | object\|null | — | 如 `{"type":"manual"}` |
| `archived_at` / `created_at` / `updated_at` | string\|null | — | ISO 8601 |

**Schedule 对象**：`type`（固定 `"cron"`）+ `expression`（标准 5 段 cron）+ `timezone`（IANA，如 `Asia/Shanghai`）；响应含 `upcoming_runs_at`（未来 5 次触发，UTC）与 `last_run_at`。

**Deployment Run 对象**：`id`(`drun_`) / `type`(`deployment_run`) / `deployment_id` / `agent` / `session_id` / `trigger_context`（如 `{"type":"manual"}`）/ `error` / `created_at`。

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/deployments` | 创建 Deployment |
| GET | `/deployments` / `/deployments/{id}` | 列出 / 获取 |
| POST | `/deployments/{id}` | 更新（merge-patch 语义，**POST 非 PATCH**） |
| POST | `/deployments/{id}/run` | 手动触发一次运行 |
| POST | `/deployments/{id}/pause` · `/unpause` · `/archive` | 暂停（可恢复）/ 恢复 / 归档（**不可逆**） |
| GET | `/deployments/{id}/runs` · `/runs/{run_id}` | 列出 / 获取运行记录（单 Deployment） |
| GET | `/deployment_runs` · `/deployment_runs/{run_id}` | 跨 Deployment 全局列出/获取 Run |

`environment_variables` 复用创建 Session 的校验：变量名匹配 `[A-Za-z_][A-Za-z0-9_]*`，保留名/前缀与重复 key 会被拒绝；响应回显按 key 排序并以换行连接的规范化字符串。

### 运行时控制（pause / unpause / run）

**`POST /deployments/{id}/run`**：手动触发一次运行，Deployment 必须为 `active`（非暂停/归档）。无需请求体。返回 HTTP 200 + Deployment Run 对象（`drun_` 前缀）。Run 对象含 `trigger_context.type="manual"`；若 CAS 无法创建 Session，返回含 `session_id:null` 与 `error` 的 Run——二者只有一个非 null。错误码：404（Deployment 不存在）、409（已归档或非 `active`）。

**`POST /deployments/{id}/pause`**：暂停——`status→"paused"`，`paused_reason→{"type":"manual"}`，定时任务停止触发。幂等调用已暂停状态返回 409。响应为完整 Deployment 对象。

**`POST /deployments/{id}/unpause`**：恢复——`status→"active"`，`paused_reason→null`。纯手动 Deployment 恢复后 `schedule` 仍为 null。响应为完整 Deployment 对象。

### 可变字段集（`POST /deployments/{id}`）

官方特别注明：**本端点用 `POST` 而非 `PATCH`，以对齐 CMA 规范**，但语义是 merge-patch（只传要改的字段）。这是 Deployment 可变面最宽的一个资源 —— 连 `agent` 和 `environment_id` 都能改：

| 字段 | 可改 | 语义与陷坑 |
|------|------|------------|
| `name` / `description` | ✓ | `name` ≤256；为空 → 400 |
| `agent` | ✓ | 字符串 ID 或 `{id,type,version}`；**对象形式必须包含 `type:"agent"`**，否则 400。可用于热升级锁定的 Agent 版本 |
| `environment_id` | ✓ | 可整体换运行环境 |
| `schedule` | ✓ **但须传全部子字段** | 必须同时带 `type` + `expression` + `timezone`——**不能只改 `expression`**；cron 非法 → 400 |
| `initial_events` | ✓ | 整体替换，仍限 **1–50** 个 |
| `resources` / `vault_ids` | ✓ | 整体替换 |
| `metadata` | ✓ | merge-patch；key→`null` 删 key；❗ **顶层传 `null` 清空全部 metadata**（[[session]] 同位置是 no-op，见 [[api-conventions]]） |
| `environment_variables` | ✓ | 传 `null` 或空字符串清空；**self-hosted Environment 不支持** |
| `status` / `paused_reason` | ✗ | 不在请求体里：暂停/恢复必须走 `/pause`、`/unpause` 端点 |
| `id` / `type` / `archived_at` / `created_at` / `updated_at` / `schedule.upcoming_runs_at` / `schedule.last_run_at` | ✗ | 服务端维护 |

❗ **引用已归档对象 → 400 `invalid_request_error`**：把 `agent` 或 `environment_id` 指向已归档的 [[agent]] / [[environment]] 会被直接拒绝。这是平台「归档阻断新引用、不影响旧引用」规则在 Deployment 侧的具体体现。注意错误表里**没有 409**，所有参数类问题都落到 400。

### 归档（`POST /deployments/{id}/archive`）—— 与 pause 完全不同

Deployment **无 `DELETE` 端点**，归档是唯一的移除路径，且它是全平台**行为最特殊的一个 archive**：

| 行为 | Deployment 归档 | 其他资源归档 |
|------|----------------|----------------|
| 重复调用 | **409 `conflict_error`（非幂等！）** | Agent / Environment / Dream 均幂等 200 |
| 可逆性 | 官方 Note 明写「**通过 API 不可逆，当前没有 unarchive 端点**」 | 同样无 unarchive |
| 对 `name` 的副作用 | **自动追加 `_archived_<unix_timestamp>` 后缀**（官方理由：释放原名供复用） | 无 |
| `Content-Type` | 请求头表标为**必选** `application/json`（尽管无请求体） | Agent / Environment 归档无此要求 |

归档后的对象状态（直接影响监控代码）：

- `archived_at` 被设置，`schedule.upcoming_runs_at` 变为 **空数组**，所有定时运行停止
- ❗ **`status` 仍为 `"active"`**，`paused_reason` 仍为 `null` —— 官方示例就是如此。判归档**只能看 `archived_at`**，`status=active` 并不代表它还会跑
- 默认列表不再显示，需 `include_archived=true`；按 ID `GET` 仍可取到
- `name` 已被改写，本地缓存的名称会失效（也意味着 Deployment 名称存在唯一性约束 [inferred]）

→ **选型结论**：只是想暂停定时调度就用 `/pause`（`status→paused`，可 `/unpause` 恢复，名称不变）；`/archive` 是**不可逆下线**，且会污染 `name`。两者都对重复调用返 409，但 pause 的 409 可以安全忽略，archive 的 409 意味着早已下线。

### 三个 Runs 列表接口区分

| 接口 | 路径 | 范围 | 额外过滤参数 | 适用场景 |
|------|------|------|------|------|
| 列出单 Deployment Runs | `GET /deployments/{id}/runs` | 某个 Deployment 的所有 Run | `triggered_after`/`triggered_before`（按触发时间） | 查看某 Deployment 的历史执行 |
| 全局列出所有 Runs | `GET /deployment_runs` | 当前用户下全部 Deployment 的 Run | `deployment_id`、`trigger_type`（`manual`/`schedule`）、`has_error`、`created_at[gt/gte/lt/lte]` | 跨 Deployment 监控所有执行活动 |
| 全局获取单 Run | `GET /deployment_runs/{run_id}` | 根据 Run ID 直接查询（无需知道父 Deployment） | — | 已有 `drun_` ID 时的便捷查询 |

三个接口均支持 `limit`（默认 20，1–100）+ `page`/`after_id`/`before_id` 游标分页，响应含 `first_id`/`last_id`/`has_more`/`next_page`，按触发/创建时间降序。单 Deployment 接口需要路径中的 `{id}`；全局接口不需要。

### 列表查询参数（`GET /deployments`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100，超限 400 |
| `page` | string | — | `next_page` 游标；不能与 `before_id`/`after_id` 同用 |
| `after_id` / `before_id` | string | — | 向后 / 向前翻页 |
| `status` | string | — | `active` 或 `paused` |
| `agent_id` | string | — | 按 Agent ID 筛选 |
| `include_archived` | boolean | `false` | 默认不含已归档 Deployment |
| `created_at[gte]` · `created_at[lte]` | string | — | ISO 8601 |

按**创建时间降序**（最新在前）；`next_page` 在 `has_more=true` 时等于 `last_id`。

## 交叉引用

- [[agent]] — 被调度执行的配置模板（支持版本锁定）
- [[environment]] — Run 运行的容器环境
- [[session]] — 每次 Run 创建的执行实例（`deployment_id` 回指本 Deployment）
- [[vault]] — 注入凭据；[[webhook]] — 可订阅 `deployment.*` / `deployment_run.*`（规划中）事件
- [[cli-cron-system]] — QoderCLI 本地 Cron 调度（跨产品对照）
- [[forward-schedule]] / [[nl-schedule-management]] — Forward 侧定时体系（可用自然语言创建）
- [[ca-billing]] — 定时运行的累积 Credits 消耗
- [[production-checklist]] — 生产上线通用建议

## 来源

- raw/cloud-agents/api/deployments/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/deployments/get-run.md [official-docs] 2026-08-15（Deployment Run 对象与 trigger_context）
- raw/cloud-agents/api/deployments/list.md [official-docs] 2026-08-15（列表查询参数与排序）
- raw/cloud-agents/api/conventions/overview.md（`/deployments` 资源）[official-docs] 2026-08-15
- raw/cloud-agents/api/deployments/run.md [official-docs] 2026-08-15（手动触发、session_id/error 互斥、409 条件）
- raw/cloud-agents/api/deployments/pause.md [official-docs] 2026-08-15（pause 状态转换与 paused_reason）
- raw/cloud-agents/api/deployments/unpause.md [official-docs] 2026-08-15（unpause 状态恢复、纯手动 schedule 仍 null）
- raw/cloud-agents/api/deployments/list-runs.md [official-docs] 2026-08-15（单 Deployment Runs 列表、triggered_after/before 参数）
- raw/cloud-agents/api/deployments/list-all-runs.md [official-docs] 2026-08-15（全局 Runs 列表、deployment_id/trigger_type/has_error 过滤）
- raw/cloud-agents/api/deployments/get-run-global.md [official-docs] 2026-08-15（全局单 Run 查询，无需 Deployment 路径）
- raw/cloud-agents/api/deployments/get.md [official-docs] 2026-08-15（单个读取，响应结构同 create；无额外查询参数）
- raw/cloud-agents/api/deployments/update.md [official-docs] 2026-08-15（**POST 非 PATCH**、可变字段集、`schedule` 须全字段、顶层 `metadata:null` 清空全部、引用已归档 Agent/Environment → 400）
- raw/cloud-agents/api/deployments/archive.md [official-docs] 2026-08-15（**重复归档 409 `conflict_error`**、官方明示不可逆且无 unarchive、`name` 追加 `_archived_<ts>`、`upcoming_runs_at` 清空、`status` 仍为 active）
