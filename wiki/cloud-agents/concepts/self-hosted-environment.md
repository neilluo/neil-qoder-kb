# Self-hosted Environment（自托管环境 Work 队列）

> `config.type = "self_hosted"` 的 [[environment]] 不启动托管云容器，而是由你自己的外部 worker 通过 Work API 领取并执行 Session work——poll 领取、ack 确认、heartbeat 续租、stop 停止。

## 概述

Self-hosted Environment 让 Session 的实际执行发生在你自己的基础设施上（自有算力/内网访问/合规隔离）。

**2026-08-15 变更**：config 不再限于严格 `{"type":"self_hosted"}`，现支持可选 `setup_script`：

```json
{"type": "self_hosted", "setup_script": "./initialize-worker.sh"}
```

`packages` 仍仅 `cloud` 可用；`networking` 已从官方文档移除（见 [[environment]] 的 [disputed] 标注）。

绑定到该 Environment 的 Session 会把待执行工作投递到一个 **Work 队列**，你的 worker 拉取并回报。⚠️ Deployment 的 `environment_variables` 在 Self-hosted 环境下不支持。

## Work item 生命周期

```
queued ──ack──→ starting ──首次 heartbeat──→ active ──stop(force=false)──→ stopping
  │                  │                          │                              │
  │                  └──────── stop(force=true) ┴──────────────────────────────┤
  └─ stop（force 任意值）─────────────────────────────────────────────────────→ stopped（终态）
```

| 状态 | 含义 | 可 heartbeat |
|------|------|-------------|
| `queued` | 可被 poll；**或已投递但尚未 ack** | ❌ 409 |
| `starting` | worker 已 ack，应开始执行 | ✅（首次 heartbeat 推进到 `active`） |
| `active` | worker 已 heartbeat 并持有租约 | ✅ |
| `stopping` | 已请求 graceful stop，worker 应 drain 并确认 | ✅ |
| `stopped` | 不再 live，不能再 heartbeat | ❌ 409 |

⚠️ `queued` 是**双重语义**状态：既包含「还没人领」也包含「已投递给某 worker 但未 ack」。两者只能靠 `/work/stats` 的 `depth` 与 `pending` 区分（见下），单看 `state` 分不出来。`starting` / `active` / `stopping` 统称 live 状态。

**Work item 对象**（前缀 `work_`）：`id`、`type:"work"`、`environment_id`、`data`（`{type:"session", id:"sess_..."}`）、`state`、`created_at`、`acknowledged_at`、`started_at`、`latest_heartbeat_at`、`stop_requested_at`、`stopped_at`、`metadata`（Session metadata 会投影为字符串 map）。

**Heartbeat 响应**：`type:"work_heartbeat"`、`last_heartbeat`、`lease_extended:true`、`state`、`ttl_seconds`（当前租约 TTL）。

**Queue stats**：`depth`（可 claim 数）、`pending`（已投递未 ack）、`oldest_queued_at`、`workers_polling`（近 30s 携带 `Worker-ID` 轮询的不同 worker 数）。

## Work API 端点

基础路径 `/environments/{environment_id}/work`：

| 方法 | 路径 | 说明 |
|------|------|------|
| **GET** | `/work/poll` | claim 一个可用 work item（一次最多 1 个） |
| GET | `/work` | 列出 work（分页，ID 升序） |
| GET | `/work/{id}` | 获取单个 work（**只读**，无查询参数） |
| POST | `/work/{id}/ack` | 确认已接收（queued→starting） |
| POST | `/work/{id}/heartbeat` | 延长 lease（推进/维持 active，返回 ttl） |
| POST | `/work/{id}/stop` | 请求或确认停止 |
| **POST** | **`/work/{id}`**（无动词后缀） | 合并 metadata（字符串 upsert / null 删除） |
| GET | `/work/stats` | 队列深度与 worker 轮询统计 |

完整前缀为 `/api/v1/cloud/environments/{environment_id}/work`。

> ⚠️ **[disputed] 两处方法/路径修正（2026-08-15）**：本表早前记为 `POST /work/poll` 与 `POST /work/{id}/update-metadata`，两者均来自 `api/conventions/overview.md` 仅给出资源基路径时的推断。本次新增的端点页明确为 **`GET /work/poll`**（poll.md）与 **`POST /work/{work_id}`**（update-metadata.md —— `update-metadata` 只是文档文件名，**不是** URL 路径段）。以端点页为准；旧记载并存于此备查。

self-hosted worker 通过 `user.tool_result` 事件回传内置工具结果（见 [[event]]）。

## Worker 认证（私有化部署第一个卡点）

**八个 Work 端点（poll / list / get / ack / heartbeat / stop / stats / update-metadata）的认证头均为 `Authorization: Bearer $QODER_PAT`**——没有环境专属 token、没有 worker 注册密钥、没有双向 mTLS，worker 就是普通 API 客户端。

| 要点 | 结论 |
|------|------|
| 凭据类型 | PAT（`pt-` 前缀，见 [[api-conventions]]）；无效/过期 → 401 `authentication_error`，无权 → 403 `permission_error` |
| `Worker-ID` 头 | **不是认证凭据**，只是 worker 自定义业务标识；仅 `poll` / `ack` 接收，且均为可选 |
| 跨端点一致性 | poll 与 ack 都传 `Worker-ID` 但**值不一致** → ack 返回 **409**；推荐全程传稳定值 |
| heartbeat / stop / stats / update-metadata | 请求头表**不接受** `Worker-ID`；租约所有权改用 `expected_last_heartbeat` 校验（见下） |

⚠️ **认证张力**：[[api-conventions]] 记载官方不建议将 PAT 用于生产（绑个人 Credits 池、难归因）、应走 SA → SAT，但 Work 端点页**均只写 `Bearer $QODER_PAT`**，未出现「PAT 或 SAT」措词。长期驻留的自托管 worker 是最需要服务账号的场景，而 SAT 是否被 Work 端点接受**无官方来源**，且 Service Token Exchange 本身至今未文档化——待澄清，切勿推断 [inferred]。

## 完整 Worker 循环时序

```
while running:
  # 1) POLL：一次最多领 1 个 item；空队列是 200 + JSON null（不是 204/[]）
  item = GET /work/poll?block_ms=999&reclaim_older_than_ms=5000   # 带 Worker-ID: w1
  if item == null: continue                    # 继续下一轮 poll，不是错误

  # 2) ACK：执行 Session work 之前必须 ack（queued → starting）
  POST /work/{item.id}/ack                     # Worker-ID 必须与 poll 一致，否则 409

  # 3) 首次 HEARTBEAT：starting → active，并拿到实际租约
  hb = POST /work/{id}/heartbeat?expected_last_heartbeat=NO_HEARTBEAT&desired_ttl_seconds=60
  #    hb.state == "active"；hb.ttl_seconds = 服务端 clamp 到 10–600s 后的真实 TTL

  execute(item.data.id)                        # data.type=="session"，data.id 为 sess_...

  # 4) 续租循环：始终回传上一次服务端返回的 last_heartbeat
  while not done:
      sleep(hb.ttl_seconds / 3)                # [inferred]：官方未给推荐间隔
      hb = POST /work/{id}/heartbeat?expected_last_heartbeat={hb.last_heartbeat}&desired_ttl_seconds=60
      # 412 → 租约已被其他 worker 接管，立即放弃本地执行，不要再写任何结果
      # hb.state == "stopping" → 控制面请求了 graceful stop，转入 drain

  # 5) STOP：没有单独的 complete/finish 端点，正常完成也走 stop
  drain()
  POST /work/{id}/stop  -d '{}'                # active → stopping；stopping → stopped
  POST /work/{id}/stop  -d '{}'                # 再调一次才到 stopped（或一次 force=true）
```

### 关键时间参数（官方确切值）

| 参数 | 值 | 越界行为 |
|------|-----|---------|
| poll `block_ms`（长轮询） | 整数 **1–999 毫秒**；省略 = 非阻塞 poll | 不在 1–999 → 400 `invalid_request_error` |
| poll `reclaim_older_than_ms` | 默认 **5000 ms**，非负整数 | 非非负整数 → 400 |
| heartbeat `desired_ttl_seconds` | 正整数；服务端将接受值 **clamp 到 10–600 秒** | 非正整数 → 400 |
| `workers_polling` 统计窗口 | 近 **30 秒** | — |

⚠️ **`block_ms` 上限只有 999 ms**——这不是常规意义上能挡 30s 的长轮询，**不到 1 秒就会返回**。空闲队列下 worker 仍需以 ~1 QPS 持续轮询，别按「一次 poll 挡 30 秒」设计频率预算。

### 两个未文档化的时间量（切勿自行假设）

1. **heartbeat 要求频率：官方未给出推荐间隔**。heartbeat.md 只定义了 TTL 的取值范围（clamp 10–600s），未说「每 N 秒必须心跳一次」。**唯一可靠依据是响应里的 `ttl_seconds`**：必须在它过期前再心跳一次。上面伪代码的 `ttl/3` 是工程惯例 [inferred]，不是官方值。
2. **`active` item 多久不心跳会被判定失联并重新派发：官方未文档化**。`reclaim_older_than_ms`（默认 5000ms）**只管 `queued` 且未 ack 的重投窗口**，不是 active 租约的回收窗口；live item 租约过期后的具体行为（自动转 stopped？重新 queued？）无官方描述。可观测到的只有：接管发生后，旧 worker 的条件 heartbeat 会收 **412**。

因此工程上的安全做法：**把 412 当作唯一权威的「我已失去租约」信号**，而不是自己算超时。

### poll 语义（`GET /work/poll`）

- **不支持批量领取**：语义为「claim 一个可用 work item」，查询参数只有 `block_ms` 与 `reclaim_older_than_ms`，**无 `limit` / `count` / `max_items`**。需要并发就开多个 worker（各自不同 `Worker-ID`）。
- **空返回的确切形式**：**HTTP 200 OK + 响应体 JSON `null`**。不是 204、不是 `{}`、不是 `[]`。客户端反序列化时必须容得下 `null` 顶层值，否则空队列就会报解析错。
- **长轮询不自动续杯**：最多等待**一次** `block_ms`；收到 `null` 后应由客户端发起下一轮 poll。
- **poll ≠ 确认执行**：poll 只表示「已投递」。领到后超过 `reclaim_older_than_ms`（默认 5s）仍未 ack，该 item **会被重新投递给其他 poller**。所以 poll 到 ack 之间不要插入耗时初始化（拉镜像、建容器）——先 ack 再准备。
- 该重投窗口是**每次 poll 请求可调**的（由发起 poll 的一方指定，而非环境级配置），意味着**不同 worker 传不同值时回收激进度不一致**；建议集群内统一 [inferred]。

### ack 语义（`POST /work/{work_id}/ack`）

❌ **ack 不能上报执行成败**。ack 的语义是「已接收，即将执行」（queued → starting）：**无请求体、无 `status` / `result` / `error` 字段，也没有平行的 nack / fail / complete 端点**。不要把它当「完成回报」用。

幂等性与重试矩阵：

| 当前状态 | 重复 ack 的行为 |
|---------|----------------|
| `queued` | 推进到 `starting`（正常路径） |
| `starting` / `active` | **可安全重试**（幂等，不报错） |
| `stopping` / `stopped` | **409 `invalid_request_error`**（冲突） |
| 已被其他 worker claim / 并发状态变化 | **409 `invalid_request_error`** |

注意这里的 409 配的是 `invalid_request_error` 而非 `conflict_error`——印证了 [[api-conventions]] 「不要用 HTTP 409 反推 `error.type`」的结论。

另两个模型：
- ack 会**触发一次即时 dispatch**，work 无需等下一次 dispatcher tick 即可推进（存在周期性 dispatcher tick 机制，周期值未文档化）。
- ack 后的**第一次 heartbeat 通常传 `expected_last_heartbeat=NO_HEARTBEAT`**。

### heartbeat 与租约所有权（`POST /work/{work_id}/heartbeat`）

两个查询参数都是可选，但语义关键：

| 参数 | 取值 | 语义 |
|------|------|------|
| `expected_last_heartbeat` | `NO_HEARTBEAT` \| 服务端上一次返回的 `last_heartbeat` 时间戳 | 乐观租约所有权校验（同 [[occ-versioning]] 的 OCC 思路）；**省略 = 无条件更新**，会直接抢走别人的租约 |
| `desired_ttl_seconds` | 正整数，服务端 clamp 到 10–600 | 期望 TTL；**以响应 `ttl_seconds` 为准**，不要假定请求值被原样采纳 |

首次成功 heartbeat 会把 `starting` 推进到 `active` 并写入 `started_at`。错误区分：

- **409 `invalid_request_error`** —— item 处于 `queued`（还没 ack）或 `stopped`（已终止），不能 heartbeat。
- **412 `precondition_failed_error`** —— `expected_last_heartbeat` 与当前 lease owner 不匹配，即**租约已被别的 worker 接管**。
- **400** —— `expected_last_heartbeat` 既不是 `NO_HEARTBEAT` 也不是 RFC 3339 时间戳；或 `desired_ttl_seconds` 非正整数。

❗ **412 `precondition_failed_error` 是本套端点特有的错误类型**，不在 [[api-conventions]] 的通用错误表里（那里只有 400/401/403/404/409/429/500）。worker 的 HTTP 错误处理分支必须单独覆盖 412。

### stop 语义（`POST /work/{work_id}/stop`）

stop 是**双用端点**：既是「请求停止」，也是 worker 的「确认已停」——因为**没有单独的完成端点**，正常结束也靠它推到终态 [inferred]。

请求体可省略；**空 body、`{}`、`{"force": false}` 三者等价**，均为 graceful stop。

| `force` | 当前状态 | 结果 |
|---------|---------|------|
| `false` | `queued` | 直接 `stopped`（跳过 `stopping`） |
| `false` | `starting` 或 `active` | `stopping`（worker 应 drain 后**再调一次**） |
| `false` | `stopping` | `stopped` |
| `false` | `stopped` | 返回现有 `stopped` item（幂等，不报错） |
| `true` | 任意 live 状态 | 直接 `stopped`，不等 graceful drain |

所以从 `active` 优雅结束需要**两次 stop 调用**（active→stopping→stopped），或一次 `force=true`。`stop_requested_at` 记录 graceful 请求时间，`stopped_at` 记录到达终态时间。

✅ **stop 的错误表里没有 409**（只有 400/401/403/404）——它是六个端点里唯一**完全幂等、对终态安全**的写接口，优雅下线时可放心重试。

### stats 可观测性（`GET /work/stats`）

返回 `type:"work_queue_stats"` 四个指标：

| 字段 | 类型 | 含义 |
|------|------|------|
| `depth` | integer | 当前**可被 claim** 的 queued item 数 |
| `pending` | integer | **最近已投递但尚未 ack** 的 queued item 数 |
| `oldest_queued_at` | string\|null | 最早 queued item 的创建时间；队列为空时 `null` |
| `workers_polling` | integer | 近 **30 秒**内携带 `Worker-ID` 轮询过的**不同** worker 数 |

❗ **可观测性缺口**（直接影响监控面板设计）：
- **没有「进行中」计数**——`starting` / `active` / `stopping` 的数量 stats **不提供**，只能用 `GET /work` 列表自行按 `state` 聚合。
- **没有「失败」计数**——状态机本身就无 `failed` 终态（成功与失败都落到 `stopped`），因此**无法从 Work API 区分成败**；执行结果得看对应 [[session]] 的状态与 [[event]] 事件流。
- `workers_polling` **只统计带 `Worker-ID` 的 poll 请求**——不传该头的 worker 在监控里是隐形的。这是推荐始终传 `Worker-ID` 的真正原因之一。

### update-metadata（`POST /work/{work_id}`）

worker 侧上报自定义标记的唯一通道，**merge-patch 语义、仅字符串 map**：

- 字符串值 = upsert key；`null` = 删除 key；**省略 `metadata` = 不修改，仅返回当前 item**。❗ 早期把它当「轻量 GET」用的写法已无必要——现在有真正只读的 `GET /work/{work_id}`（见下），应优先用 GET，避免用写端点做轮询。
- **值必须是 string 或 `null`**：出现数字/布尔/嵌套对象 → 400 `invalid_request_error`。worker 上报进度百分比、耗时等数值时**必须先转字符串**。
- `Content-Type: application/json` 在该端点是**必选**（stop 上它是可选）。
- Session 创建 work item 时，**Session metadata 会被投影到这个字符串 map**（官方示例里的 `job: daily-report` 就是这样来的），worker 写入新 key 时不会洗掉它们。
- 典型用途：回写承接身份与定位信息（如 `worker: byoc-worker-01`、内部 job id、主机名），供事后归因——因为 `Worker-ID` 头**并不会**出现在 work item 对象的任何字段里 [inferred]。

### 获取单个 Work（`GET /environments/{environment_id}/work/{work_id}`）

纯只读查询，**无查询参数、无请求体**，返回完整 Work item 对象。它补上的是一个工程缺口：此前想看某个 work 的当前状态，只能要么扫 `GET /work` 分页列表，要么拿写端点 `POST /work/{id}`（省略 `metadata`）当 GET 用。

| 关注点 | 结论 |
|-------|------|
| 适用场景 | 单 item 状态轮询、崩溃重启后用本地持久化的 `work_id` 恢复上下文、事后归因 |
| 可读到的状态机信息 | `state` + 四个时间戳（`acknowledged_at` / `started_at` / `latest_heartbeat_at` / `stop_requested_at` / `stopped_at`），可完整重建上文状态机的推进轨迹 |
| ❌ 拿不到的 | **响应不含 `ttl_seconds`**——租约剩余时间仍只能从 heartbeat 响应得到；也拿不到 `Worker-ID`（它从不落到对象字段上） |
| 404 合并语义 | `not_found_error` 的触发条件是「**Environment 或 work item 不存在**」——两者无法区分，重试前得先确认 `environment_id` 本身有效 |
| 403 | `permission_error`（无权限执行此操作） |

⚠️ 它**不能代替过滤**：无任何查询参数（没有 `state` 过滤），要按状态聚合仍得用 `GET /work` 自行分组（参见上文可观测性缺口）。

### 列出 Work 队列（`GET /environments/{environment_id}/work`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100；非正整数或 >100 → 400 |
| `page` | string | — | 上次响应 `next_page` 游标 |
| `before_id` / `after_id` | string | — | 返回该 work item ID 之前 / 之后的记录 |

`page`、`before_id`、`after_id` **不能同时使用**（同传多个 → 400）。

❗ **排序方向与其他资源相反**：Work 列表按 **ID 升序**返回，该顺序**等同于队列创建顺序**（FIFO 语义）；而 [[agent]]/[[environment]]/[[deployment]] 等列表均为降序（最新在前）。写 worker 时不要把降序假设搬过来。

此次新增的 6 个端点页**未推翻上述 FIFO 结论，也未重申**——它仍只有 list.md 一处来源。但需补两点限定：
1. FIFO 描述的是**列表返回顺序**，`poll` 页并未声明 claim 一定按 ID 升序投递，严格的投递公平性**未文档化** [inferred]。
2. 即使投递按 FIFO，`reclaim_older_than_ms` 的重投机制意味着**同一 item 可被多次投递**，所以是至少一次投递、非严格单次；worker 对 Session 的副作用需自己幂等。

专属错误码：**400 `invalid_request_error` —— Environment 不是 `self_hosted`**（对 cloud 环境调 Work 接口直接报错）；404 `not_found_error` —— Environment 不存在。响应信封同通用分页：`data` + `first_id` / `last_id` / `has_more` / `next_page`（`has_more=true` 时 `next_page` 等于 `last_id`）。

该「非 self_hosted → 400」校验在**全部八个 Work 端点上一致存在**（poll / list / get / ack / heartbeat / stop / stats / update-metadata 错误表均列出），即 Work API 与 [[environment]] 的 `config.type` 硬绑定：不是 `self_hosted` 的环境，整套队列协议不可用。注意这也意味着**把一个已有 work 的环境改回 `cloud`（见 [[environment]] 的 config 整体替换语义）会一次性推倒整套 worker 链路**：连只读的 list/get 都会开始返 400，worker 将彻底失去可观测性 [inferred]。

### 与 Session resources 的限制

❗ **Self-hosted Environment 当前不支持 Session `resources`**（即 `github_repository` / `file` / `memory_store` 挂载均不可用，见 [[session]]）。需要挂载仓库、文件或记忆库的任务必须跑在 `cloud` 环境；自托管 worker 需自行准备这些输入。另：Deployment 的 `environment_variables` 在自托管下也不支持。

## 交叉引用

- [[environment]] — `cloud` vs `self_hosted` 环境类型；所有 Work 端点都校验 `config.type`
- [[session]] — work 队列承载的是 Session 执行工作（`data.id` 为 `sess_`），执行成败也只能从 Session 侧判定
- [[event]] — worker 回传工具结果与观察执行进展的事件流
- [[occ-versioning]] — `expected_last_heartbeat` 是租约版本的乐观并发控制（但冲突返 412，不是 409）
- [[container-sandbox]] — 托管 `cloud` 环境的容器规格（对照：cloud 规格不再承诺固定值）
- [[ca-billing]] — 沙箱计费（自托管算力不计沙箱费）[inferred]
- [[api-conventions]] — 认证、错误、ID 前缀（`work_`）；注意 412 不在其通用错误表
- [[production-checklist]] — 上生产前的检查项（worker 端凭据与重试策略）

## 来源

- raw/cloud-agents/api/environments/work/schemas.md [official-docs] 2026-08-15
- raw/cloud-agents/api/environments/work/list.md [official-docs] 2026-08-15（列表查询参数、**ID 升序 = 队列创建顺序**、self_hosted 校验错误码）
- raw/cloud-agents/api/environments/work/poll.md [official-docs] 2026-08-15（**GET** 方法、`block_ms` 1–999、`reclaim_older_than_ms` 默认 5000、空队列 200+`null`、`Worker-ID` 非凭据、不支持批量）
- raw/cloud-agents/api/environments/work/ack.md [official-docs] 2026-08-15（queued→starting、starting/active 可重试、stopping/stopped → 409、Worker-ID 不一致 → 409、即时 dispatch、无成败上报字段）
- raw/cloud-agents/api/environments/work/heartbeat.md [official-docs] 2026-08-15（TTL clamp **10–600s**、`expected_last_heartbeat`=`NO_HEARTBEAT`\|时间戳、**412 `precondition_failed_error`**、queued/stopped → 409）
- raw/cloud-agents/api/environments/work/stop.md [official-docs] 2026-08-15（双用语义、空 body=force:false、完整状态转换表、queued+force:false→stopped、无 409）
- raw/cloud-agents/api/environments/work/stats.md [official-docs] 2026-08-15（`depth` / `pending` / `oldest_queued_at` / `workers_polling` 四指标与各自统计口径）
- raw/cloud-agents/api/environments/work/update-metadata.md [official-docs] 2026-08-15（实际路径 **POST `/work/{work_id}`**、merge-patch、仅 string\|null、Content-Type 必选）
- raw/cloud-agents/api/environments/work/get.md [official-docs] 2026-08-15（只读 `GET /work/{work_id}`、无查询参数、响应不含 `ttl_seconds`、404 合并 Environment 与 work item、403 `permission_error`、同样有非 self_hosted → 400 门控）
- raw/cloud-agents/api/sessions/create.md [official-docs] 2026-08-15（Self-hosted 不支持 Session resources）
- raw/cloud-agents/environments.md [official-docs] 2026-08-15（self_hosted config + setup_script、外部 worker 通过 Work API poll/ack/heartbeat/stop）
- raw/cloud-agents/api/conventions/overview.md [official-docs] 2026-08-15（Work 资源基路径 `/environments/{environment_id}/work`）
