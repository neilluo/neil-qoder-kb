# Memory Store（持久化记忆）

> 让 [[agent]] 的学习成果与工作产出跨 [[session]] 持久保留。层级结构：**Store → Memory → Version**，每次变更自动生成不可变版本快照。

## 概述

Session 结束后 Agent 上下文默认消失；Memory Store 提供持久化。ID 前缀：Store `memstore_`、Memory `mem_`、Version `memver_`。

## 对象结构

**Memory Store**：`id`、`type:"memory_store"`、`name`、`description`、`status`（`active`/`archived`）、`entry_count`、`total_size`、`metadata`、时间戳。

**Memory**：`id`(`mem_`)、`memory_store_id`、`path`（相对路径，不能以 `/` 开头或含 `..`）、`content`（仅创建/更新/单条查询返回）、`content_size_bytes`、`content_sha256`、`version`（从 1 递增）、`metadata`。内容 ≤100 KB。

**Memory Version**：`id`(`memver_`)、`memory_id`、`operation`（`created`/`updated`/`deleted`）、`redacted` + `redacted_at`、`content`（单条查询且未 redact 时返回）、`content_sha256`。

## 版本控制与 Redaction

- **每次写入都产生一个新 version**：`create` / `update` / `delete` 三种写操作各记一条快照，对应 `operation` 枚举 `created` / `updated` / `deleted`（删除记为 tombstone 版本，即删除后版本历史仍在）。没有「静默原地改写」的写路径。
- Memory 对象自身的 `version` 是**整数计数器**（创建时 `1`，每次更新 +1）；版本快照对象另有独立 ID `memver_...`。两者不要混用：`GET /memory_versions/{memver_...}` 只认 `memver_` ID，不接受整数。
- 更新用**乐观并发控制**：传上次读到的 `content_sha256`，与服务端不一致返回 **409**（须重新 GET 再重试）。该字段可选——不传即「最后写入胜出」。
- Store 归档后（`status:"archived"`）memory 与 version **仍可读**，但任何写操作（create/update/delete memory）返回 **409**。

### Redact 的确切语义

`POST /memory_stores/{id}/memory_versions/{memory_version_id}/redact`

| 问题 | 答案 |
|------|------|
| 就地还是新版本？ | **就地改写该条 version**，不产生新版本、不产生新 `operation` 记录。被改写的只是内容存储；版本元数据（`path`、`content_size_bytes`、`content_sha256`、`operation`、`created_at`）**全部保留**用于审计 |
| 可否撤销？ | **不可撤销**。内容是「永久移除」（permanently remove），无 unredact 端点；对同一版本重复调用返回 **409 `invalid_request_error`**（已经 redact 过） |
| 粒度？ | **整条 version 的 `content`**。不支持按字段、按片段、按正则脱敏，也不能只 redact 某条 memory 的「当前内容」——redact 的对象只能是某个 `memver_` 快照 |
| 如何判定已脱敏 | 版本对象 `redacted:true` + `redacted_at`（RFC 3339）；`content` 字段在 redact 后不再返回（`GET /memory_versions/{vid}` 仅在**未 redact** 时返回 `content`） |

> ⚠️ 合规操作注意：redact **只清历史快照**，不动 memory 的当前内容。要让一条误写入密钥的 memory 彻底不可读，需两步——先 `POST /memories/{mid}` 用干净内容更新（这会再产生一个 `updated` 版本），再对**所有**含密文的历史 `memver_` 逐个 redact。漏掉任一版本，内容仍可通过 `GET /memory_versions/{vid}` 取回。

## 生命周期：归档 vs 删除 vs redact（三者不可互相替代）

三个「移除」动作作用在**不同层级**、给出**不同的可逆性**，合规场景必须区分：

| | `POST /memory_stores/{id}/archive` | `DELETE /memory_stores/{id}` | `POST …/memory_versions/{vid}/redact` |
|------|------|------|------|
| 作用层级 | 整个 Store | 整个 Store | **单条 version 的 `content`** |
| 语义 | **软删/冻结写入** | **硬删，级联** | 内容永久移除，元数据留存 |
| 响应 | 完整 Store 对象，`status:"archived"` + `archived_at` 置位、`updated_at` 刷新 | `{"id":"memstore_…","type":"memory_store_deleted"}` | 版本对象 `redacted:true` + `redacted_at` |
| 事后能否 GET | **能**——Store、memory、version 全部仍可读 | 不能，后续一律 404 | 版本对象仍可 GET，但**不再返回 `content`** |
| 事后能否写 | **不能**：create / update / delete memory 一律 409 | — | Store 未归档时其余写操作照常 |
| 能否恢复 | **官方文档未记载 unarchive 端点**（`raw/cloud-agents/api/memory-stores/` 全量镜像下无 unarchive 页）→ 归档大概率单向 `[inferred]` | **不可恢复**（delete 页明写「永久删除，不可恢复」） | **不可撤销**，重复 redact → 409 |
| 状态前置条件 | 只能归档 `active`；**已归档再归档 → 409 `invalid_request_error`** | **`active` 与 `archived` 均可删**（无需先归档） | 未 redact 过的版本 |

**归档 ≠ 数据消失**：归档只关掉写入通道，历史 version 的 `content` 依旧能被 `GET /memory_versions/{vid}` 完整读出。因此**归档对泄露密钥毫无补救作用**。

**删除是唯一一次性抹掉全部版本历史的手段**：`DELETE /memory_stores/{id}` 明确「连同其下所有 memory 和 version 一并删除」——这是级联删除，不会因为 Store 里还有 memory 而报 409。

### 误写入密钥的正确处置序列（合规）

按「是否必须保留这个 Store」分两条路：

1. **可以整体弃用 Store（推荐，最彻底）**：直接 `DELETE /memory_stores/{id}`。一次调用级联清掉所有 memory 与所有 version，无需逐条 redact，也不必先归档。
2. **必须保留 Store / 保留其它 memory**：顺序**不能颠倒**——
   1. `POST /memory_stores/{sid}/memories/{mid}` 用干净内容覆盖（产生一个新的 `updated` 版本，当前内容自此干净）；
   2. `GET /memory_stores/{sid}/memory_versions?memory_id=mem_…` 列出该 memory 的**全部**历史版本；
   3. 对每一条含密文的 `memver_` 逐个 `redact`（漏一条即仍可取回）；
   4. 如需冻结，最后才 `archive`。

> ⚠️ 顺序陷阱：**先 `archive` 会把第 1 步锁死**（归档后 update memory 返回 409），届时当前内容里的密钥就再也改不掉了，只剩「删整个 Store」一条路。
> 归档后能否仍执行 `redact`：官文只声明归档禁止「创建或更新 memory」，未把 redact 列入禁止项 → 推测仍可 redact `[inferred]`，但别依赖，按上面的顺序做最安全。

### 删除正在被 Session 挂载的 Store 会怎样

**官方文档未记载**。`DELETE /memory_stores/{id}` 的错误码表只有 401 / 404——**既没有 409「仍被活跃 Session 引用」，也没有任何关于已挂载 Session 的说明**。对比 [[file]]：`DELETE /files/{id}` 明确列出 409 `conflict_error`「文件仍被活跃资源引用」。

据此推断：Memory Store 的删除**不做引用检查**，正在通过 `resources[]` 挂载它的运行中 Session 会留下悬空引用 `[inferred]`（沙箱内 `/data/.qoder/awareness/` 下的文件在删除后是否即刻消失、Agent 的后续读写是否报错，均未文档化）。生产上请**先确认无活跃 Session 引用再删**，或改用 `archive` 只冻结写入。

## 在 Session 中使用

创建 Session 时通过 `resources[]` 关联：`{type:"memory_store", memory_store_id, access:"read_write"|"read_only", instructions?}`。sandbox 内每条 memory 平铺挂在 **`/data/.qoder/awareness/<memory.path>`**（无 memory_store/mem_ 命名层级，Agent 只按 path 读文件）。

> ⚠️ Breaking change（现已官方化）：关联 Memory Store 必须走 `resources[]`；顶层 `memory_store_ids` 字段已废弃。

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST/GET | `/memory_stores` · `/{id}` | 创建 / 列出 / 获取 / 更新（POST `/{id}`） |
| POST/DELETE | `/memory_stores/{id}/archive` · `/{id}` | 归档 / 删除 |
| POST/GET | `/memory_stores/{id}/memories[/{mid}]` | Memory 增删查改（含 `content`） |
| GET | `/memory_stores/{id}/memory_versions[/{vid}]` | 版本列表 / 单版本（含 `content`） |
| POST | `/memory_stores/{id}/memory_versions/{vid}/redact` | Redact 版本 |

### 创建请求体（`POST /memory_stores`）

| 字段 | 类型 | 必选 | 约束 |
|------|------|------|------|
| `name` | string | **是** | 1–255 字符，**不含控制字符** |
| `description` | string | 否 | ≤1024 字符；❗ Store 被关联时**会写入 Agent 的 system prompt**（因此它是行为指令而非纯注释） |
| `metadata` | object | 否 | 最多 **16 对**；key 1–64 字符；value ≤512 字符 |

错误码：400 `invalid_request_error`（`name` 缺失/非法或 `metadata` 非法）、401 `authentication_error`。创建后 `status:"active"`、`entry_count:0`、`total_size:0`。

### Store 更新的可变字段集（`POST /memory_stores/{id}`）

方法是 **POST（不是 PATCH / PUT）**，路径即单体资源路径，所有字段可选、省略即保持不变：

| 字段 | 可否修改 | 约束与语义 |
|------|------|------|
| `name` | ✅ | 1–255 字符，不含控制字符 |
| `description` | ✅ | ≤1024 字符；**传空字符串可清空**。❗ 它会进 Agent 的 system prompt，所以清空/改写 = 即时改变 Agent 行为指令 |
| `metadata` | ✅ | **补丁语义**：key 设为字符串 = upsert，key 设为 `null` = 删该 key，省略整个字段 = 保持不变 |
| `content` / memory 内容 | ❌ | **Store 更新接口根本没有 `content` 字段**——改记忆内容必须走 `POST /memory_stores/{sid}/memories/{mid}` 子资源接口 |
| `status` / `archived_at` | ❌ | 只能由 `/archive` 端点改，不接受直接赋值 |
| `entry_count` / `total_size` | ❌ | 服务端派生只读 |

两个容易踩坑的差异：

- **`metadata` 在 Store 更新里是补丁（upsert + null 删除），而 [[skill]] 的 `PUT /skills/{id}` 里是整体替换**。同一套 API 下两种语义，别套用封装。
- **Store 更新无 OCC**：无 `If-Match`、无 `version` 字段、错误码里**也没有 409**（只有 400/401/404），即元数据层面是“最后写入胜出”。对比 memory 内容更新有 `content_sha256` OCC（见 [[occ-versioning]]）。附带推论：错误码表里没有「Store 已归档」的 409，**已归档 Store 似乎仍能改名/改元数据** `[inferred]`（归档只锁 memory 写入）。

> `GET /memory_stores/{id}` 无任何查询参数（无 `include=` 之类展开项），返回形状与列表元素一致；错误码仅 401 / 404。想看 memory 内容必须再调子资源接口。

### Memory 读写契约

注意**更新用 POST 而非 PUT/PATCH**（与 Store 更新一致），路径即单条资源路径。

| 操作 | 方法 + 路径 | 请求体 | 返回 |
|------|------------|--------|------|
| 创建 | `POST /memory_stores/{sid}/memories` | `path`（**必填**，≤1024 字符，不能以 `/` 开头、不能含 `..`）、`content`（**必填**，≤100 KB）、`metadata`（≤16 对 / key 1–64 / value ≤512） | Memory 对象**含 `content`**，`version:1` |
| 获取 | `GET /memory_stores/{sid}/memories/{mid}` | — | Memory 对象**含 `content`** |
| 更新 | `POST /memory_stores/{sid}/memories/{mid}` | `content`（**必填**，≤100 KB）、`content_sha256`（可选 OCC）、`metadata` | 更新后的 Memory 对象含 `content`；自动新建版本快照 |
| 删除 | `DELETE /memory_stores/{sid}/memories/{mid}` | — | `{"id":"mem_...","type":"memory_deleted"}`；记一条 `deleted` 版本 |
| 列出 | `GET /memory_stores/{sid}/memories` | 查询参数 `path_prefix` | `{data, has_more, first_id, last_id}`，**不含 `content`** |

错误码（memory 级）：

| HTTP | type | 触发条件 |
|------|------|---------|
| 400 | `invalid_request_error` | `path` 非法（越权路径/超长），或 `content` 为空 / 超 100 KB |
| 404 | `not_found_error` | Store 或 memory 不存在 |
| 409 | `invalid_request_error` | Store 已归档；**`path` 已存在**（创建）；`content_sha256` 不匹配（更新） |

> `path` 在 Store 内**唯一**：创建同 path 直接 409，创建接口**不是 upsert**——改内容必须走更新接口。

### 版本列表与单版本读取

版本是 Store 级集合（`/memory_stores/{sid}/memory_versions`），**不挂在 memory 路径下**；按单条 memory 过滤要用查询参数 `memory_id=mem_...`。

| 操作 | 方法 + 路径 | 内容返回 |
|------|------------|---------|
| 列出版本 | `GET /memory_stores/{sid}/memory_versions?memory_id=mem_...` | **不返回 `content`**，只有 `content_size_bytes` + `content_sha256` + `operation` + `redacted` |
| 获取单版本 | `GET /memory_stores/{sid}/memory_versions/{memver_...}` | 返回完整 `content`，**除非已 redact** |

版本列表响应信封为 `{data, has_more, first_id, last_id}`。⚠️ 官方文档**未记载** memory / memory_versions 两个列表的 `limit`、`page`、`after_id`/`before_id` 参数（唯一记载的查询参数分别是 `path_prefix` 和 `memory_id`），但响应里给了 `has_more`/`first_id`/`last_id` 游标字段——推测沿用 [[api-conventions]] 的通用游标分页 `[inferred]`，大量版本历史的翻页方式待官方澄清。版本列表错误码：401 `authentication_error`、404 `not_found_error`（Store 不存在）。

### 列表查询参数（`GET /memory_stores`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100，超限 400 |
| `page` | string | — | 不透明游标；与 `after_id`/`before_id` 互斥 |
| `after_id` / `before_id` | string | — | 向后 / 向前翻页，不能同时传 |
| `include_archived` | boolean | `false` | 默认不返回已归档 Store |
| `name` | string | — | 按名称**前缀**搜索，不区分大小写 |
| `created_at[gte]` · `created_at[lte]` | string | — | RFC 3339 |

## 交叉引用

- [[dream]] — 异步整理 Memory Store（Copy-on-Write，克隆到输出副本）
- [[session]] — 通过 resource 挂载，`read_write`/`read_only`
- [[memory-vs-files]] — 记忆存储 vs 文件 API 选型
- [[occ-versioning]] — `content_sha256` 并发控制（注：Store 元数据更新无 OCC）
- [[skill]] — 对比：metadata 更新为整体替换、且无 archive 只能硬删
- [[vault]] — 对比：同样 archive + delete 双轨，但重复归档不报 409
- [[file]] / [[api-conventions]]

## 来源

- raw/cloud-agents/memory-stores.md [official-docs] 2026-08-15
- raw/cloud-agents/api/memory-stores/schemas.md [official-docs] 2026-08-15（Store / Memory / Version 对象字段）
- raw/cloud-agents/api/memory-stores/create.md [official-docs] 2026-08-15（必填性与长度/metadata 限制、description 进 system prompt）
- raw/cloud-agents/api/memory-stores/list.md [official-docs] 2026-08-15（查询参数与游标互斥）
- raw/cloud-agents/api/sessions/create.md [official-docs] 2026-08-15（顶层 `memory_store_ids` 已不支持，改走 `resources[]`）
- raw/cloud-agents/api/memory-stores/create-memory.md [official-docs] 2026-08-15（path/content/metadata 必填性与限制、path 唯一 409）
- raw/cloud-agents/api/memory-stores/get-memory.md [official-docs] 2026-08-15（单条查询返回 content）
- raw/cloud-agents/api/memory-stores/update-memory.md [official-docs] 2026-08-15（POST 更新、content_sha256 OCC、自动新建版本）
- raw/cloud-agents/api/memory-stores/delete-memory.md [official-docs] 2026-08-15（memory_deleted 信封、deleted tombstone 版本）
- raw/cloud-agents/api/memory-stores/list-memories.md [official-docs] 2026-08-15（path_prefix、列表不含 content、响应信封）
- raw/cloud-agents/api/memory-stores/list-versions.md [official-docs] 2026-08-15（Store 级版本集合、memory_id 过滤、operation/redacted 字段）
- raw/cloud-agents/api/memory-stores/get-version.md [official-docs] 2026-08-15（单版本含 content，已 redact 除外）
- raw/cloud-agents/api/memory-stores/redact-version.md [official-docs] 2026-08-15（永久移除内容、保留审计元数据、重复 redact 409）
- raw/cloud-agents/api/memory-stores/get.md [official-docs] 2026-08-15（无查询参数/无展开项，仅 401/404）
- raw/cloud-agents/api/memory-stores/update.md [official-docs] 2026-08-15（POST 更新、可变字段仅 name/description/metadata、metadata 补丁与 null 删 key、无 OCC 无 409）
- raw/cloud-agents/api/memory-stores/archive.md [official-docs] 2026-08-15（归档后仍可读但禁写、重复归档 409 invalid_request_error）
- raw/cloud-agents/api/memory-stores/delete.md [official-docs] 2026-08-15（永久删除且级联 memory+version、active/archived 均可删、错误码无引用冲突 409）
