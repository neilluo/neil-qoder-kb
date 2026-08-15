# Forward Schedule（定时触发）

> [[forward-mode]] 的定时执行配置：绑定一个 Identity + Template + 初始事件 + 触发策略 + 执行策略，按 cron/once/interval 触发或手动执行，每次触发生成一个 Schedule Run。

## 概述

Schedule（前缀 `sched_`）让 Forward Template 按计划自动运行。`POST /forward/schedules` 关键字段：`identity_id`（必填）、`template_id`（必填）、`name`（必填）、`initial_events`（必填，当前支持 `user.message`）、`environment_id`（必填）、`trigger_policy`、`execution`、`metadata`。

## 触发策略 trigger_policy

| type | expression | 说明 |
|------|-----------|------|
| `cron` | 标准 5 段 cron（`0 9 * * *`）+ `timezone`（IANA，必填） | 分钟级；**不支持秒/6 段** |
| `once` | ISO 8601 绝对时间（`2026-06-23T09:00:00`） | 触发一次；无 offset 时须给 `timezone`；须晚于当前 ≥1 分钟；终态后自动归档 |
| `interval` | ISO 8601 duration（`PT15M`/`PT1H`/`P1D`） | 固定间隔，最小 1 分钟 |
| `manual` | 省略/空 | 不自动触发，仅 `/run` 手动执行 |

响应含服务端计算的 `upcoming_runs_at` 与 `last_run_at`。触发过频返回 `trigger_policy_too_frequent`。

## 执行策略 execution

| 字段 | 默认 | 说明 |
|------|------|------|
| `session_mode` | `new_session` | `new_session`（每次新建）/ `reuse_session`（复用固定 Session） |
| `max_concurrent_runs` | 1 | 同一 Schedule 最大并发 Run |
| `max_attempts` | 1 | 单 Run 尝试上限，**仅接受 1 或 2**（2=失败后由服务端至多重试一次） |
| `timeout_ms` | 300000 | 单次尝试超时 |

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/forward/schedules` | 创建（HTTP 创建不接受 `sinks`，返回 `sinks:[]`） |
| POST | `/forward/schedules/{id}` | 更新（merge-patch；**路径就是资源本身，没有 `/update` 后缀**） |
| POST | `/forward/schedules/{id}/run` | 手动触发一次（manual 专用） |
| GET | `/forward/schedules` · `/{id}` | 列出 / 获取（归档 Schedule 仍可按 ID 查询） |
| POST | `/forward/schedules/{id}/pause` · `/unpause` · `/archive` | 暂停 / 恢复 / 归档 |
| GET | `/forward/schedule_runs` · `/forward/schedule_runs/{run_id}` | Schedule Run（前缀 `srun_`）列出 / 获取。**路径用下划线 `schedule_runs`**，Run 是挂在 `/forward` 下的一级资源，不是 `/schedules/{id}/runs` 子资源 |

### 列表查询

**`GET /forward/schedules`**：

| 参数 | 类型 | 是否必填 | 说明 |
|------|------|------|------|
| `identity_id` | string | 是 | Schedule 所属 Identity ID |
| `template_id` | string | 否 | 按 Template 过滤 |
| `status` | string | 否 | `active` 或 `paused` |
| `include_archived` | boolean | 否 | 默认 `false` |
| `limit` | integer | 否 | 默认 20，最大 100 |
| `after_id` / `before_id` | string | 否 | 游标分页（互斥） |

响应中每个 Schedule 含完整字段；`sinks` 为 Pairing Sink 数组（`type:im_channel` + `channel_pairing_id`），无显式 Sink 时为 `[]`。实际 Channel 路由由服务端解析。归档 Schedule 仅在 `include_archived=true` 时返回。

**`GET /forward/schedule_runs`**：

| 参数 | 类型 | 是否必填 | 说明 |
|------|------|------|------|
| `identity_id` | string | 是 | Run 所属 Identity ID |
| `schedule_id` | string | 否 | 收敛到单个 Schedule |
| `status` | string | 否 | `pending` / `running` / `completed` / `failed` / `skipped` |
| `trigger_type` | string | 否 | `schedule` 或 `manual` |
| `has_error` | boolean | 否 | 只返回有/无错误的 Run |
| `limit` | integer | 否 | 默认 20，最大 100 |
| `after_id` / `before_id` | string | 否 | 游标分页（互斥） |

注意 `identity_id` 在**列表**接口是必填的，而在单条 `GET /forward/schedule_runs/{run_id}` 上只是可选的「额外归属约束」——想查一条 Run 只要有 `run_id` 就够。完整 Run 对象形状见下方「Schedule Run 对象」。

### 运行时控制（run / pause / unpause）

**`POST /forward/schedules/{id}/run`**：手动触发一次 Run，Schedule 必须为 `active`（已归档返回 409 `schedule_archived`，已暂停返回 409 `schedule_not_active`）。接口返回时 Run 已创建但执行不一定完成。若达到 `execution.max_concurrent_runs`，仍创建一条 `status=skipped`、`error.type=concurrency_limit_reached` 的 Run。新 Run 从 `attempt=1` 开始，`max_attempts=2` 时服务端可能自动重试。

**`POST /forward/schedules/{id}/pause`**：暂停，`status→"paused"`，`paused_reason.type="manual"`。**暂停后既不自动触发也不允许手动 `/run`**。请求体可省略。

**`POST /forward/schedules/{id}/unpause`**：恢复为 `active`，但**不立即创建 Run**——下一次计划触发时间由 `trigger_policy` 重新计算。请求体可省略。

除 API 外，终端用户可在会话内用自然语言创建/查询/删除 Schedule，前提是 Template 开启 `managed_tool_config.enabled_tools`（`create_forward_schedule` / `list_forward_schedules` / `delete_forward_schedule`，默认关闭）。两条路径产生同一类 `sched_` 对象。细节见 [[nl-schedule-management]]。

补充频率约束：`cron`/`interval` 不得小于 1 分钟；`once` 的**相对延迟**形式不受频率下限约束（仅要求 > 0），与上表「绝对时间须晚于当前 ≥1 分钟」是两种形式。[official-docs]

## 更新与归档

### 更新（可变字段集）

`POST /forward/schedules/{schedule_id}`，**merge-patch 语义**：请求体中出现的字段被更新，未出现的保持不变。

| 字段 | 语义 |
|------|------|
| `name` / `description` / `environment_id` | 直接替换 |
| `template_id` | 可改（换绑 Template）——但会牵连 Sink，见下 |
| `initial_events` | 数组**整体替换** |
| `execution` | **合并**更新，未出现的子字段保持原值 |
| `trigger_policy` | 整体替换；传 **`null` = 改为 `{"type":"manual"}`**（不是「清空」） |
| `sinks` | 缺省保留；`null` 或 `[]` 清空；非空时只能是**一个** Pairing Sink，整体替换 |
| `metadata` | 合并；某个 key 的 value 传 `null` 表示**删除该 key** |

**锁死字段**：`identity_id` 不在请求体里——Schedule 的归属 Identity 创建后不可迁移。`upcoming_runs_at` / `last_run_at` 是服务端计算的响应字段，不接受写入；`trigger_policy` 更新只收 `type`/`expression`/`timezone` 三个配置字段。

三个容易踩的坑：

1. **`execution.max_attempts: null` 是类型错误，不是「恢复默认」。** 省略 `execution`、传 `execution: null`、传 `{}`、或传不含 `max_attempts` 的局部对象，这四种都保留当前值；唯独显式写 `"max_attempts": null` 会被当作参数类型错误。想改回默认请显式传 `1`。越界值返回 400 `invalid_request`。
2. **换 `template_id` 时必须同时处理 Sink。** 若现有 Sink 是 Pairing Sink，同一个请求里必须一起清空（`null`/`[]`）或替换为匹配新 Template 的 Pairing，否则返回 400 `unsupported_sinks_input`。Pairing 还必须属于当前用户、状态 `active`、且与 Schedule 的 Identity 和**最终** Template 都匹配。
3. **Sink 只能给 `channel_pairing_id`。** `channel_id`、`channel_type`、渠道外部用户、Conversation 等原始路由字段一律不接受，实际路由由服务端解析。

### 归档（生命周期终态）

`POST /forward/schedules/{schedule_id}/archive`（可选 `Idempotency-Key`，无请求体）。

**判断一个 Schedule 是否已归档，要看 `archived_at`，不能看 `status`** —— 归档响应里 `status` 仍然是 `active`，官文明确写「`status` 只表达 `active` 或 `paused`；归档状态通过 `archived_at` 表达」。这与 Template 的 `status:"archived"` 是两套不同的表达方式（三种归档标记的横向对照见 [[forward-mode]]）。

归档后：不再调度，且**不允许更新、暂停、恢复或手动执行**；历史 Schedule Run 仍可查询；官文称其为「生命周期终态」，没有 unarchive 端点。列表侧需 `include_archived=true` 才返回。

> ⚠️ 重复归档、以及归档后调 update，都返回 **409，但 `type` 是 `invalid_request_error`（code `schedule_archived`）而不是 `conflict_error`** —— 和 Forward 其他资源的 409 信封不一致。**请按 `code` 分支，不要按 `type`。**

## Schedule Run 对象

`GET /forward/schedule_runs/{run_id}` 返回完整执行记录。除 `schedule_id`/`identity_id`/`template_id`/`created_at` 外：

| 字段 | 说明 |
|------|------|
| `session_id` | 本次执行创建或使用的 Session；可为 `null`（如 Session 都没建起来就失败） |
| `status` | `pending` / `running` / `completed` / `failed` / `skipped`；后三者为终态，**可轮询本接口直到终态** |
| `trigger_context` | `{type}`：`schedule`（自动触发，额外带 `scheduled_at`）或 `manual` |
| `error` | 结构化失败/跳过原因；`completed` 时为 `null` |
| `error_message` | 面向展示的文案；结构化信息仍在 `error` 里 |
| `result_payload` | 主流程文本结果 |
| `push_sink` / `push_status` / `push_finished_at` | IM 投递侧：Sink 类型（未配置投递为 `null`）、状态（`pending`/`succeeded`/`failed`/`skipped`）、结束时间 |
| `attempt` | 实际执行到第几次，**从 1 起**；`execution.max_attempts=2` 且服务端完成自动重试时可为 2 |
| `triggered_at` / `started_at` / `completed_at` / `duration_ms` | 触发、开始、结束时间与耗时（毫秒） |

**主流程状态与投递状态相互独立**：`status=completed` 配 `push_status=failed` 是合法组合（Agent 跑完了但 IM 没推出去）。做告警时两个都要看。

### `error.type` 三值与 `skipped` 的成因

| `error.type` | 含义 |
|---|---|
| `concurrency_limit_reached` | 同一 Schedule 已达 `execution.max_concurrent_runs`，**本次触发已记录但不会执行** → 这就是 `skipped` 的来源 |
| `session_creation_failed` | 创建或绑定 Forward Session 失败 |
| `execution_failed` | Template 执行失败 |

即：`skipped` 不代表「没发生」，而是「留了痕但没跑」。所以按 Run 条数统计成功率时必须先按 `status` 过滤掉 `skipped`，否则并发限流会被误算成失败。想避免 skipped 就调大 `max_concurrent_runs` 或拉开触发间隔。

重试由服务端按失败类型判断，**参数错误、权限错误、并发限制、超时、连接中断都不保证重试**——`max_attempts=2` 只是上限，不是承诺。以 `attempt` 字段为准。

错误码只有两个：404 `schedule_run_not_found`（不存在、跨租户，**或不满足传入的 `identity_id` 约束**——猜不到 ID 和猜错归属返回同一个码）、401 `authentication_required`。

### 与 Deployment Run 的差异

[[deployment]] 的 Run（`drun_` 前缀，`type:"deployment_run"`）只有 `agent`（含 `version`）/`created_at`/`deployment_id`/`error`/`id`/`session_id`/`trigger_context` 七个字段：

| 点 | Schedule Run（`srun_`） | Deployment Run（`drun_`） |
|---|---|---|
| `status` | 有，五态 | **没有** —— 无法轮询运行状态，只能去看 `session_id` 对应的 Session |
| `attempt` / 重试 | 有，`max_attempts` 最多 2 次 | **没有**，不暴露重试语义 |
| 时间字段 | `triggered_at`/`started_at`/`completed_at`/`duration_ms` | 只有 `created_at`，**无耗时** |
| IM 投递 | `push_sink`/`push_status`/`push_finished_at` | **没有**（Managed 侧无 IM Sink 概念） |
| 绑定对象 | `template_id` + `identity_id` | `agent`（带 `version`，锁到 Agent 快照） |
| 路径 | `/forward/schedule_runs/{id}`（一级资源） | `/cloud/deployments/{id}/runs/{run_id}`（子资源，另有全局变体） |
| `type` 字段 | 响应中**未出现** | `"deployment_run"` |

实践差别：Schedule Run 可以只靠这一个端点轮询到终态并拿到耗时与投递结果；Deployment Run 拿不到状态，必须回到 Session 侧观测。

## 交叉引用

- [[forward-mode]] — 三级配置与 Identity / Template；归档标记的三种表达方式与各资源可变字段集横向对照
- [[nl-schedule-management]] — 会话内自然语言管理 Schedule（需托管工具）
- [[forward-channel]] — IM 触发；[[forward-batch]] — JSONL 批量触发
- [[deployment]] — Managed Mode 的定时调度（对照：Deployment 绑 Agent，Schedule 绑 Template+Identity）
- [[cli-cron-system]] — QoderCLI 本地 Cron（跨产品对照）
- [[api-conventions]] — 错误码约定

## 来源

- raw/cloud-agents/api/forward/schedules/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/schedules/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/schedule-runs/list.md [official-docs] 2026-08-15
- raw/cloud-agents/natural-language-schedule-management.md（自然语言入口与频率约束）[official-docs] 2026-08-15
- raw/cloud-agents/api/forward/schedules/run.md [official-docs] 2026-08-15（手动触发、并发上限仍创建 skipped Run、attempt=1 起、重试语义）
- raw/cloud-agents/api/forward/schedules/pause.md [official-docs] 2026-08-15（暂停同时阻止手动 /run、paused_reason.type=manual）
- raw/cloud-agents/api/forward/schedules/unpause.md [official-docs] 2026-08-15（恢复不立即创建 Run、下次触发时间由 trigger_policy 重算）
- raw/cloud-agents/api/forward/schedules/get.md [official-docs] 2026-08-15（status 只表达 active/paused、归档靠 archived_at、归档后仍可按 ID 查询、不暴露运行时私有字段）
- raw/cloud-agents/api/forward/schedules/update.md [official-docs] 2026-08-15（merge-patch、可变/锁死字段、trigger_policy null=manual、max_attempts null 是类型错误、换 template_id 须同时处理 Pairing Sink）
- raw/cloud-agents/api/forward/schedules/archive.md [official-docs] 2026-08-15（生命周期终态、archived_at 非空而 status 不变、409 用 invalid_request_error + schedule_archived）
- raw/cloud-agents/api/forward/schedule-runs/get.md [official-docs] 2026-08-15（Run 完整字段、error.type 三值、skipped 成因、push_status 与主状态独立、identity_id 单查时可选）
- raw/cloud-agents/api/deployments/get-run.md [official-docs] 2026-08-15（对照用：Deployment Run 无 status/attempt/耗时/push_* 字段）
