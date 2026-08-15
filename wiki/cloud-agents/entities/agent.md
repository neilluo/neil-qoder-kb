# Agent（配置模板）

> 可复用、可版本化的 Agent 配置：定义模型、系统提示词、工具集、MCP、Skill 与多 Agent 协作。Agent 本身不执行任务，绑定它的 [[session]] 才执行；修改 Agent 不影响已运行的 Session。

## 概述

Agent 是一份"岗位说明书"。一个 Agent 可被多个 Session 复用，采用**乐观并发控制（OCC）**做版本管理。ID 前缀 `agent_`，`type` 固定 `"agent"`。

## 字段参考

| 字段 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `id` | string | — | `agent_` 前缀 + 32 位十六进制 |
| `name` | string | 是 | schema 限 1–256 字符；叙事文档建议 **≤ 64** 以保证可读，建议 `团队-用途` 短横线命名 |
| `description` | string | 否 | ≤2048 字符 |
| `model` | string\|object | 是 | 模型标识，见下方 |
| `system` | string | 否 | 系统提示词，≤100000 字符 |
| `tools` | array | 否 | 工具配置，≤128，默认 `[]`，含内置工具集 / Browser Use Beta / MCP / custom，见 [[tools]] |
| `mcp_servers` | array | 否 | MCP server 列表，≤20，默认 `[]` |
| `skills` | array | 否 | Skill 绑定（`{type,skill_id,version?}`，`version` 省略/`"latest"` 跟随最新，数字钉版），≤20，见 [[skill]] |
| `multiagent` | object\|null | 否 | 协调器配置，见 [[managed-agents-threading]] |
| `metadata` | object | 否 | 自定义键值，用于标记筛选 |
| `version` | integer | — | 版本号，从 1 递增 |
| `archived_at` / `created_at` / `updated_at` | string\|null | — | UTC ISO 8601 |

## model：字符串或对象

- **字符串**：`"ultimate"` —— 直接用模型 ID（见 [[model]]）
- **对象**：`{"id":"ultimate","effort":"high","context_window":200000}` —— `effort` 取值须在该模型 `efforts` 内（`none`/`low`/`medium`/`high`/`xhigh`/`max`），`context_window` 须在 `available_context_windows` 内

响应按提交形态回显。Session 嵌入的 `agent.model` 会额外返回只读 `effective_context_window`（已考虑 Environment override）。

## 版本管理（OCC）

- 创建时 `version=1`，每次成功更新自动 +1
- 更新**必须**携带当前 `version`：缺失 → 400 `invalid_request_error`；过期 → 409 `conflict_error`（`"Version conflict. Expected version N, got M."`）
- 数组字段（`tools`/`mcp_servers`/`skills`）显式传入时**整体替换**；未传字段 merge 保留
- 生产建议在创建 Session 时用 `{"id":...,"type":"agent","version":N}` 锁版本

**什么会产生新版本快照**（这是锁版本策略的前提）：

| 操作 | `version` 递增 | 新增版本快照 |
|------|--------------|-------------|
| `POST /agents`（创建） | —（起始 1） | ✓ |
| `POST /agents/{id}`（更新） | ✓ +1 | ✓ |
| `POST /agents/{id}/archive`（归档） | **✗ 不递增** | **✗ 不新增** |

即**版本快照只由 update 产生**；归档只写 `archived_at` 与 `updated_at`，不影响版本轴，因此已锁定某版本的 Session / [[deployment]] 不会因归档而指向空快照。

## 可变字段集（`POST /agents/{id}`）

更新是 **merge 语义**：未传的可选字段保持原值。

| 字段 | 可改 | 说明 |
|------|------|------|
| `version` | **必传** | OCC 校验值，不传就更新失败 |
| `name` / `description` / `system` | ✓ | 限制同创建（1–256 / ≤2048 / ≤100000） |
| `model` | ✓ | string 或 object（含 `effort` / `context_window`） |
| `tools` / `mcp_servers` / `skills` | ✓ | **整体替换**（非追加），上限 128 / 20 / 20 |
| `metadata` | ✓ | merge-patch：字符串 upsert，`null` 删 key |
| **`multiagent`** | **✅ 可改（实测）** | `api/agents/update.md` 请求体表**未列**该字段，据此曾推断「创建后不可改」—— **实测推翻**：update 传 `multiagent` 不会报「字段不支持」，而是进入**语义校验**（见下）。换拓扑无需新建 Agent。见 [[managed-agents-threading]] |
| `id` / `type` / `version`（响应）/ `archived_at` / `created_at` | ✗ | 服务端维护 |

更新特有错误码（其余同创建）：**409 `conflict_error`** 版本不匹配；403 `permission_error` 无权更新；404 Agent 不存在。改 `tools` 时若新数组含 `browser_toolset_20260714`，**同样需带 `x-qoder-beta` 头**（与创建一致，否则 400）。

## 归档（`POST /agents/{id}/archive`）

Agent **无 `DELETE` 端点**，归档是唯一的移除路径（跨资源对照见 [[api-conventions]]）：

- 无请求体，返 200 + 完整 Agent 对象，`archived_at` 与 `updated_at` 同时写入归档时刻
- **幂等**：重复归档不报错（错误表无 409）
- **归档后仍可 `GET /agents/{agent_id}` 直接访问**，只是不再出现于 `GET /agents` 默认列表（需 `include_archived=true`）
- 无 unarchive 端点；归档不递增 version、不产生快照（见上表）

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/agents` | 创建（version=1） |
| GET | `/agents` · `/agents/{id}` | 列出 / 获取 |
| GET | `/agents/{id}?version=N` · `/agents/{id}/versions` | 版本快照 / 版本历史（按版本号降序，最新在前） |
| POST | `/agents/{id}` | 更新（须带 version） |
| POST | `/agents/{id}/archive` | 归档（幂等；仍可按 ID GET） |

### 获取单个 Agent（`GET /agents/{id}`）

唯一的查询参数是 `version`，且它**会改变响应的 schema**：

| `version` | 响应形状 |
|-----------|---------|
| 不传 | 当前 **Agent 对象** |
| 传正整数 | 该版本的 **Agent version snapshot** |
| 非正整数 | **400 `invalid_request_error`**（不是 404） |

不存在的 Agent ID → 404，消息形如 `Agent 'agent_nonexistent' was not found.`。

### 版本历史（`GET /agents/{id}/versions`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100，超限 400 |
| `page` | string | — | 上次响应 `next_page` 游标 |

响应结构与普通列表相同（`data[]`/`first_id`/`last_id`/`has_more`/`next_page`），但 **`first_id`/`last_id` 是版本号字符串（如 `"2"`、`"1"`）而非 Agent ID**——这与其他列表端点不同。`has_more=true` 时 `next_page = last_id`。每个数据项是对应版本时刻的完整 Agent 快照。归档 Agent 不会新增版本快照。

### 创建请求头（`POST /agents`）

| 头部 | 必选 | 说明 |
|------|------|------|
| `Authorization` | 是 | `Bearer <PAT>` |
| `Content-Type` | 是 | `application/json` |
| `Idempotency-Key` | 否 | **幂等键，防重复创建** |
| `x-qoder-beta` | 用 Browser Use 时必填 | `tools` 含 `browser_toolset_20260714` 时必须包含 `browser-use-2026-07-14` |

### 创建错误码要点

| HTTP / type | 触发条件 |
|------|------|
| 400 `invalid_request_error` | 缺 `name` 或 `model`；`name` 非字符串（`Field 'name' must be a string.`）或 >256 |
| 400 | `model.effort` 不在 `none`/`low`/`medium`/`high`/`xhigh`/`max` 内；`model.context_window` 非正整数 |
| 400 | **传入了 `model.speed`**——该字段已被 `model.effort` 取代 |
| 400 | `tools` >128；`skills` >20；`mcp_servers` 或 `skills` 格式错误 |
| 400 | `multiagent.type` 不是 `"coordinator"`；`multiagent.agents` 为空或 >20；引用的 Agent ID 不存在 |
| 400 | 设了 `multiagent` 但 `tools` 缺 `agent_toolset_20260401` |
| 400 | 用 `browser_toolset_20260714` 但未带 Beta 请求头 |
| 503 `feature_not_available` | Browser Use 暂时不可用 |

### 列表查询参数（`GET /agents`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100，超限 400 |
| `page` | string | — | 上次响应 `next_page` 游标 |
| `include_archived` | boolean | `false` | 默认**不含**已归档 Agent |
| `created_at[gte]` · `created_at[lte]` | string | — | RFC 3339 |

## 交叉引用

- [[session]] — 绑定 Agent 快照执行任务
- [[tools]] — 内置/MCP/自定义工具与权限；[[skill]] — 领域技能绑定
- [[model]] — 可选模型目录与调优字段
- [[managed-agents-threading]] — `multiagent` 协调器模式
- [[occ-versioning]] — 版本冲突机制；[[deployment]] — 定时调度 Agent
- [[api-conventions]] — 错误信封与 ID 前缀

## 来源

- raw/cloud-agents/define-agent.md [official-docs] 2026-08-15
- raw/cloud-agents/api/agents/schemas.md [official-docs] 2026-08-15
- raw/cloud-agents/api/agents/create.md [official-docs] 2026-08-15（请求头、必填性、限制值与错误码）
- raw/cloud-agents/api/agents/list.md [official-docs] 2026-08-15（列表查询参数与归档过滤）
- raw/cloud-agents/api/agents/list-versions.md [official-docs] 2026-08-15（版本历史 first_id/last_id 为版本号字符串、归档不产生快照）
- raw/cloud-agents/api/agents/get.md [official-docs] 2026-08-15（`version` 查询参数切换响应 schema、非正整数 → 400）
- raw/cloud-agents/api/agents/update.md [official-docs] 2026-08-15（可变字段集、`version` 必传、merge 语义、请求体无 `multiagent`、409 文案）
- [verified-by-api] 2026-08-15：**`multiagent` 实际可通过 update 修改**，推翻了“请求体表未列 → 不可改”的 `[inferred]`：传 `{"version":1,"multiagent":{...}}` 返 400 但错误是语义类——先报 `multiagent requires tools to include agent_toolset_20260401.`，补上 `tools` 后改报 `multiagent.agents must contain at least one entry.`，**全程无任何“字段不支持”类错误**（对比：`memory_store_ids` 会明确返 `Field '...' is not supported.`）；OCC 实测吻合：`POST /cloud/agents/{id}` 带 `version:1` 改 `name` 返 200 且 `version` 递增为 2
- raw/cloud-agents/api/agents/archive.md [official-docs] 2026-08-15（幂等、归档后仍可 GET、不递增 version 不产生快照、无 DELETE 端点）
