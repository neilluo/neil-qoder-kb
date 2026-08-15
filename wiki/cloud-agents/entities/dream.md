# Dream（记忆整理）

> 异步记忆整理任务：系统启动专用 Agent 回顾近期会话，对 [[memory-store]] 进行合并、删减和补充，解决记忆积累导致的重复、过时与遗漏。

## 概述

Memory Store 中的记忆会随使用不断累积，出现重复、过时或遗漏。**Dream** 提供异步的记忆整理能力——系统克隆输入 Memory Store 得到独立输出副本，创建一个内置的 **Memory Consolidation Agent** 回顾近期会话，在副本上执行合并/删除/补充，原始 Memory Store 全程不被修改。

- **ID 前缀**：`drm_`；对象 `type` 固定为 `"dream"`
- **典型耗时**：1–5 分钟，取决于 Memory Store 大小与回顾会话数

## 工作流程

```
POST /dreams
  → 克隆输入 Memory Store，生成独立输出副本
  → 创建 Dreaming Session（内置 Memory Consolidation Agent，不出现在普通 Session 列表）
  → Agent 读取近期会话 → 合并/删除/补充记忆
  → status=completed → outputs 返回整理后的 Memory Store ID + files_touched
```

## Dream 对象字段

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | string | Dream ID，`drm_` 前缀 |
| `type` | string | 固定 `"dream"` |
| `status` | string | 见下方状态枚举 |
| `inputs` | array | 输入列表（`memory_store` 必含且仅一个 + 可选 `sessions`） |
| `outputs` | array | 输出列表（`{type:"memory_store", memory_store_id, files_touched[]}`） |
| `model` | object | 使用的模型，形如 `{"id":"auto"}` |
| `instructions` | string | 自定义整理指令，最长 4096 字符 |
| `session_id` | string\|null | 关联的 Dreaming Session ID（运行后填充） |
| `usage` | object | Token 用量（input/output/cache_creation/cache_read） |
| `error` | object\|null | 失败详情（`type` 如 `no_output`/`internal_error` + `message`） |
| `created_at` / `ended_at` / `archived_at` | string\|null | UTC 时间戳（`ended_at` 仅终态有值） |

**status 枚举**：`pending`（等待）→ `running`（整理中）→ `completed`（完成，outputs 有结果）/ `failed`（error 有原因）/ `canceled`（已取消）。

## 输入与可选参数

| 参数 | 说明 |
|------|------|
| `inputs[].type: "memory_store"` | 整理数据源，**不会被修改**（必含，仅一个） |
| `inputs[].type: "sessions"` | 指定重点回顾的 Session ID，最多 100 个 |
| `model` | `auto`（默认）/ `lite` / `ultimate`，见 [[model]] |
| `instructions` | 自定义指令（如"重点关注 Python 项目约定"），≤4096 字符 |

## 安全设计

- **Copy-on-Write**：输入 Memory Store 永不被修改，所有写入发生在克隆副本上（原库完全不受影响）。
- **最小权限**：Dreaming Agent 仅可用 `memory`、`session_list`、`session_read` 三个工具，**无法执行代码或访问网络**。
- **Single-flight**：每用户同一时间只能有一个活跃 Dream（`pending`/`running`），重复创建返回 **409**。

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/dreams` | 创建 Dream（返回 201） |
| GET | `/dreams` | 列出 Dreams |
| GET | `/dreams/{id}` | 获取详情 |
| POST | `/dreams/{id}/cancel` | 取消运行中的 Dream（`pending`/`running` 可取消；已取消再调用幂等返回 200；`completed`/`failed` 终态返回 400） |
| POST | `/dreams/{id}/archive` | 归档 Dream（**仅终态可归档**，见下） |

❌ **无 `DELETE /dreams/{id}`**：Dream 只能软删（归档），没有硬删端点，也没有 unarchive。跨资源软删/硬删全景见 [[api-conventions]]。

### 归档（`POST /dreams/{id}/archive`）

Dream 是唯一对**归档前置状态**有硬性要求的资源：

| 归档时 `status` | 结果 |
|----------------|------|
| `completed` / `failed` / `canceled` | 200，设置 `archived_at`，其余字段（含 `status`）保持原值 |
| `pending` / `running` | **400 `invalid_request_error`** —— 必须先 `POST /dreams/{id}/cancel` 再归档 |
| 已归档 | **幂等 200**（不报 409） |

错误表只有 400 / 401 / 404，**没有 409**：状态不合法走 400，与 [[deployment]] 归档的 409 形成对照。

→ 工程写法：清理历史 Dream 时先读 `status`，非终态先 cancel（cancel 对已取消也幂等 200）再 archive；归档后默认不出列表，需 `include_archived=true` 才能看到，按 ID `GET` 始终可取。

### 列表查询参数（`GET /dreams`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100，超限 400 |
| `include_archived` | boolean | `false` | 是否包含已归档 Dream |

按**创建时间倒序**返回。注意：Dream 列表是当前唯一**无游标参数**的核心资源列表——官方查询参数表只有 `limit` 与 `include_archived`，**无 `page`/`after_id`/`before_id`**，响应示例也只有 `data`、不含 `has_more`/`next_page`/`first_id`/`last_id`。故大于 100 条时如何翻页尚无官方说明 [inferred]。

## 交叉引用

- [[memory-store]] — Dream 的输入源（只读）与输出目标（克隆副本）
- [[session]] — Dreaming Session 是运行时创建的内部 Session；可指定重点回顾的 Session
- [[model]] — Dream 支持 `auto`/`lite`/`ultimate` 模型档位
- [[memory-vs-files]] — 记忆存储与文件 API 的选型
- [[api-conventions]] — 错误信封与 409 冲突约定

## 来源

- raw/cloud-agents/dreams.md [official-docs] 2026-08-15
- raw/cloud-agents/api/dreams/create.md [official-docs] 2026-08-15
- raw/cloud-agents/api/dreams/schemas.md [official-docs] 2026-08-15（Dream 对象、status 枚举、usage/error 结构）
- raw/cloud-agents/api/dreams/list.md [official-docs] 2026-08-15（查询参数、排序；无游标字段）
- raw/cloud-agents/api/dreams/cancel.md [official-docs] 2026-08-15（取消幂等语义：pending/running 可取消，已取消幂等 200，terminated 态返回 400）
- raw/cloud-agents/api/dreams/get.md [official-docs] 2026-08-15（单个读取，无查询参数、响应结构同 Dream 对象）
- raw/cloud-agents/api/dreams/archive.md [official-docs] 2026-08-15（**仅终态可归档**、pending/running → 400、重复归档幂等 200、归档后 `status` 不变、无 DELETE 端点）
