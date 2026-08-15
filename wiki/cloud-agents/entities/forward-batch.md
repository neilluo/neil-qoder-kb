# Forward Batch（JSONL 批量任务）

> [[forward-mode]] 的异步批量执行：上传一个 JSONL 输入文件，Forward 校验后在闲时窗口内自动调度执行，完成后生成 output.jsonl / error.jsonl 供下载。

## 概述

Batch（前缀 `batch_`）适合大规模离线任务。每行 JSONL 是一个独立任务，指定要用的 Template + Identity + 请求体。

**JSONL 行格式**：`custom_id`（单 Batch 内唯一，用于结果对应）、`template_id`、`identity_id`、`body`（传给 Session 的请求体，如 `{"input":"..."}`）。先经 [[file]] API 以 `purpose=session_resource` 上传获得 `input_file_id`。

> ⚠️ **输入文件请上传到 Forward 侧的 Files 接口**：`POST /api/v1/forward/files`（`multipart/form-data`，成功 **201 Created**），而不是 Managed 的 `POST /api/v1/cloud/files`（成功 200）。这不只是路径差异 —— Managed 侧 multipart **请求体**上限约 **5 MB**，而 Forward 侧 `file` **内容**上限为 **200 MiB**；单批可达 10,000 行的 JSONL 往往装不进 5 MB，**200 MiB 才是让大批量输入可行的那个限制**。两侧超限**都返回 400**（不是 413）；Forward 侧额外有 **429 `rate_limit_error` = 上传容量不足**（配额语义）。完整对照见 [[forward-mode]] 的「Forward Files vs Managed Files」一节。

> 另一个跨两套接口的矛盾：Forward 上传接口的 Form 字段表只有 `file`/`name`/`metadata`，**同样没有 `purpose`**。也就是说本页上文要求的 `purpose=session_resource` 在**两套** Files 上传接口的字段表中都不存在 —— 这条矛盾因此不是 Managed 侧独有的文档遗漏，而是横跨 Forward 与 Managed（两说并存的详情见 [[file]] 的 `[disputed]`）。`.jsonl` 能否上传同理：Forward 侧也只写「只接受文本类文件」而未列白名单。

## 创建与字段

`POST /forward/batches`：
- `input_file_id`（必填，JSONL 文件 ID）
- `completion_window`（必填，`24h`/`48h`/`72h`；超时进入 `expired`）
- `metadata`（≤16 key，key ≤ 64 字符且不得含 NUL（U+0000），value 任意 JSON 类型，整体序列化后 ≤2KB）

响应含 `id`、`object:"batch"`、`status`、`created_at`、`expires_at`、`request_counts`（total/pending/running/completed/failed/cancelled/expired，恒有 `total = 各项之和`）。`output_file_id`/`error_file_id` 在终态后出现。

## 状态机

非终态：`validating`（校验）→ `queued`（等闲时窗口）→ `processing` → `cancelling`/`expiring`/`finalizing`。终态：`completed`、`failed`、`cancelled`、`expired`。

## 校验与限制

创建阶段拦截并标记为 `failed`（写入 error.jsonl，不阻塞其他行）：JSON 解析失败、必填缺失、`custom_id` 重复、工具权限为 `always_ask`/`always_deny`（无人值守不允许）。限制：单批 ≤ **10,000 行**、全局并发 **50** task、调度在闲时窗口（默认 22:00–08:00）。用户未完成 Batch 达上限返回 429。

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/forward/batches` | 创建（需先上传 JSONL） |
| GET | `/forward/batches` · `/{id}` | 列出 / 查询（轮询到终态） |
| POST | `/forward/batches/{id}/cancel` | 取消 |
| GET | `/forward/batches/{id}/output.jsonl` · `/error.jsonl` | 下载结果 / 错误文件 |

### 列表查询

`GET /forward/batches` 查询参数：

| 参数 | 类型 | 说明 |
|------|------|------|
| `status` | string | 按状态过滤 |
| `limit` | integer | 默认 20，最大 100 |
| `after_id` / `before_id` | string | 游标分页（互斥） |

响应包含 `object:"list"` 包装（其他 Forward list 端点无此字段）+ `data[]` + `first_id` + `last_id` + `has_more`。`has_more=true` 时用 `last_id` 作为 `after_id` 翻页。仅返回当前 PAT 用户创建的 Batch；`output_file_id`/`error_file_id` 在终态后出现。

### 详情查询（轮询终态）

`GET /forward/batches/{batch_id}` 是感知终态的**唯一**手段（无 webhook / 无事件流）。三个字段需特别注意：

| 字段 | 行为 |
|------|------|
| `usage` | **预留字段，v1 固定为 `null`** —— 不要指望从 Batch 详情拿用量/Credit，得逐条回到 Session 侧统计 |
| `error_message` | Batch **级**错误描述，**仅 `status=failed` 时出现**；单行失败不进这个字段，而是进 error.jsonl |
| `output_file_id` / `error_file_id` | 未生成时是**省略**（key 不存在）而非 `null`；`error_file_id` 在无失败行时也省略。客户端要用「key 是否存在」判断，不能直接取值比对 |

错误码只有两个：404 `batch_not_found`（不存在**或跨用户访问**——别人的 Batch 不返 403 而是 404，不泄露存在性）、401 `authentication_required`。

> Batch **没有删除也没有归档端点**：唯一的中止手段是 `cancel`（且只对非终态有意义），进入终态后记录就留在列表里，只能靠 `status` 过滤。这使 Batch 成为 Forward 里**既不能归档也不能删**的孤例（各资源移除语义横向对照见 [[forward-mode]]）。输出文件依然有 30 天保留期，到期后下载返 410 `file_expired`，但 Batch 对象本身不随之消失。

### 取消（cancel）

**`POST /forward/batches/{id}/cancel`**（可选 `Idempotency-Key`）：

- 已处于终态的 Batch 幂等返回 200，不做任何操作
- 取消流程：`validating|queued|processing → cancelling` → 清空 Redis 队列、标记 pending 任务为 `cancelled` → 对每个 running task 调用 `CancelSession` → 最后一个 task 完成后驱动 finalize → 终态 `cancelled`
- 若仍有 running task，响应 `status="cancelling"`（中间态）；无 running task 则直接返回 `cancelled`
- 取消是异步操作，需轮询详情确认终态

### 输出文件下载

**`GET /forward/batches/{id}/output`**：Batch 必须处于终态，否则返回 400 `batch_not_ready`。

- 返回 OSS 预签名下载链接（`url`）+ `expires_at`（需在此之前完成下载）
- 文件保留期 **30 天**，超期后返回 **410 `file_expired`**
- 下载文件名固定为 `batch-{batch_id}-output.jsonl`
- 失败行在 `error.jsonl`，通过 Batch 详情的 `error_file_id` 字段获取（路径相同，改为 `/error.jsonl`）

这个「返回 JSON 预签名链接 + `expires_at`」的形态与 Forward 通用文件下载 `GET /forward/files/{file_id}/content` 一致（也与 Managed [[file]] 的 `/content` 一致 —— 三者都**不是二进制、不是 302 重定向**，均需两步下载）。差别在错误码：Batch 输出多了未终态 **400 `batch_not_ready`** 与超 30 天 **410 `file_expired`**；而 Forward 通用文件下载只记载 401/403/404/500·502·503，**无 409/410**（Managed 侧反而有 409 非 ready 与 410 已删除）。

## 交叉引用

- [[forward-mode]] — Template / Identity 定义；Forward Files 与 Managed Files 的完整差异
- [[file]] — JSONL 输入与结果文件（`purpose=session_resource` 的 `[disputed]`）
- [[forward-schedule]] / [[forward-channel]] — Forward 的其他触发方式
- [[api-conventions]] — 错误码与限流

## 来源

- raw/cloud-agents/api/forward/batches/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/batches/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/forward/batches/cancel.md [official-docs] 2026-08-15（5步取消流程、cancelling中间态、终态幂等）
- raw/cloud-agents/api/forward/batches/get-output.md [official-docs] 2026-08-15（OSS预签名链接、30天保留期、410 file_expired）
- raw/cloud-agents/api/forward/batches/get.md [official-docs] 2026-08-15（usage v1 固定 null、error_message 仅 failed 出现、文件 ID 未生成时省略、404 batch_not_found 含跨用户访问、无删除/归档端点）
- raw/cloud-agents/api/forward/files/upload.md [official-docs] 2026-08-15（输入 JSONL 应走 `POST /forward/files`：201 Created、200 MiB 内容上限、表单字段无 `purpose`）
- raw/cloud-agents/api/forward/files/download.md [official-docs] 2026-08-15（通用文件下载同为 JSON 预签名链接，错误码与 Batch 输出下载的差异）
