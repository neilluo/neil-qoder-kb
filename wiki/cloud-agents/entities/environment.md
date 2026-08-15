# Environment（运行环境）

> [[session]] 运行的容器模板：环境类型（云端 / 自托管）、网络策略、预装依赖、启动脚本。每个 Session 启动时基于指定 Environment 创建隔离运行实例。

## 概述

Environment 是 Session 的基础设施层。ID 前缀 `env_`，`type` 固定 `"environment"`。核心是 `config.type`：

- **`cloud`** —— 平台托管容器（可配 packages / setup_script）
- **`self_hosted`** —— 由你的外部 worker 执行，现支持 `type` + 可选 `setup_script`，见 [[self-hosted-environment]]

## 字段参考

| 字段 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `id` / `type` | string | — | `env_` 前缀 / `"environment"` |
| `name` | string | 是 | 环境名称 |
| `description` | string | 否 | 默认 `""` |
| `config.type` | string | 是 | `"cloud"` 或 `"self_hosted"` |
| `config.packages` | object | 否 | 仅 cloud，请求侧只有 `apt`/`npm`/`pip` 可安装，见下方 |
| `config.setup_script` | string | 否 | ≤64KB；cloud 与 self_hosted 均可用 |
| `metadata` | object | 否 | 自定义键值 |
| `archived_at` / `created_at` / `updated_at` | string\|null | — | UTC |

## 网络策略（cloud）

> ⚠️ **[disputed] 2026-08-15**：官方文档重构后，`config.networking` 已从 `environments.md`、`api/environments/*.md`、`container-reference.md` 中**完全移除**（grep 无 `network` / `allowed_hosts` / `allow_mcp_servers`）。下述网络策略基于 2026-07-21 文档与实测，**是否仍受支持待确认**：可能是（a）字段保留但文档下线，或（b）能力已下线。新集成请勿依赖。旧结论保留如下：

> ✅ **[verified-by-api] 2026-08-15 —— `config.networking` 仍完全生效，上述 `[disputed]` 已定案为「文档下线，能力未下线」**：
>
> 实测 `POST /cloud/environments` 传 `config.networking` → **200**，四个字段原值回显；
> 更具决定性的是：**即使请求体完全不传 `networking`，响应也会回显它的默认值**
> `{"type":"limited","allowed_hosts":[],"allow_package_managers":false,"allow_mcp_servers":false}`
> —— 说明它是 Environment 对象的常驻字段，不是兼容残留。
>
> 实测还修正了下表一处错误：`type` 枚举确为 `limited` / `unrestricted` / `allowed_hosts`
> 三值（传其它值 → 400 `Field 'config.networking.type' must be one of: limited, unrestricted, allowed_hosts.`），
> **但 `allowed_hosts` 会被静默归一化为 `limited`**：传
> `{"type":"allowed_hosts","allowed_hosts":["example.com"]}` 回显为
> `{"type":"limited","allowed_hosts":["example.com"]}` —— 不报错、不提示。
> 想靠 `type` 字段判断“是否白名单模式”的代码会失效，应改看 `allowed_hosts` 是否非空。

**必须对象格式**（字符串简写会返回 400）：

| 模式 | 值 | 说明 |
|------|-----|------|
| 完全开放 | `{"type":"unrestricted"}` | 访问任意外部地址 |
| 受限 | `{"type":"limited","allow_package_managers":true}` | 仅已知安全服务与包管理器 |
| 白名单 | `{"type":"allowed_hosts","allowed_hosts":[...]}` | 仅指定主机名 |

响应回显字段：`type`（默认 `limited`）、`allowed_hosts`（默认 `[]`）、`allow_package_managers`（默认 `false`）、`allow_mcp_servers`（默认 `false`）。注意：MCP 工具调用走独立固定出口 IP（见 [[container-sandbox]]），与沙箱网络策略互不影响。

## 预装依赖与启动脚本

### `config.packages`

官方现明确区分**请求可用**与**响应保留**：

| 包管理器 | 状态 | 说明 |
|------|------|------|
| `apt` | ✅ 可安装 | 系统包 |
| `npm` | ✅ 可安装 | 支持 `@version` |
| `pip` | ✅ 可安装 | 支持 `==` 版本 |
| `cargo` / `gem` / `go` | ⚠️ **仅响应保留字段** | 官方标注「当前不支持通过该字段安装依赖」 |

> **[disputed]**：2026-07-21 实测曾记录六种均可用 [verified-by-api]；2026-08-15 官方文档明确 `cargo`/`gem`/`go` 为不生效的保留字段 [official-docs]。两结论并存；**以官方为准，安装 Rust/Ruby/Go 依赖请改用 `setup_script`**（传了也可能静默不装，不报错）。

### `config.setup_script`

sandbox 准备阶段、**packages 安装之后**执行的 shell：`/bin/bash -lc`，≤ 64KB，超时 **10 分钟**，非零退出会导致 Session 启动失败并回带 exit code + stderr。执行成功写完成标记，本次 sandbox 不重复执行，沙箱回收重建后再执行。

`self_hosted` 现也支持该字段，例如 `{"type":"self_hosted","setup_script":"./initialize-worker.sh"}` —— 旧结论「config 必须严格为 `{"type":"self_hosted"}`」已失效。

## `config.type = self_hosted` 的行为差异

选了 `self_hosted` 后，**该 Environment 不启动托管容器**，Session 执行改由你的外部 worker 通过 Work 队列领取（完整协议与时序见 [[self-hosted-environment]]）：

| 维度 | `cloud` | `self_hosted` |
|------|---------|---------------|
| 执行载体 | 平台托管容器（[[container-sandbox]]） | 你自己的 worker 进程/集群 |
| `config.packages` | ✅ apt/npm/pip | ❌ 仅 `cloud` 可用 |
| `config.setup_script` | ✅ | ✅（2026-08-15 新增支持） |
| Work API（`/environments/{id}/work/*`） | ❌ **全部报 400 `invalid_request_error`** | ✅ 唯一可用场景 |
| Session `resources` 挂载 | ✅ | ❌ 不支持（见 [[session]]） |
| Deployment `environment_variables` | ✅ | ❌ 不支持 |

❗ **硬绑定关系**：Work 队列的**每一个端点（poll / list / get / ack / heartbeat / stop / stats / update-metadata）错误表里都列了「Environment 不是 `self_hosted` → 400 `invalid_request_error`」**。即队列协议完全受 `config.type` 门控，对 cloud 环境调任何一个都会直接报错（不是 404，也不是静默空返回）。

另两点供私有化部署选型参考：
- worker 侧调用这些端点**用的就是 `Authorization: Bearer $QODER_PAT`**，无环境专属 token；`Worker-ID` 请求头只是业务标识，不是凭据。
- 队列里的工作项是独立资源，ID 前缀 **`work_`**，`environment_id` 回指本 Environment。

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/environments` | 创建 |
| GET | `/environments` · `/environments/{id}` | 列出 / 获取 |
| POST | `/environments/{id}` | 更新（`config` 为**整体替换**，见下） |
| POST | `/environments/{id}/archive` · DELETE `/environments/{id}` | 归档（软，幂等）/ 删除（硬，被引用时 409） |
| GET | `/environments/{id}/work` · `/work/{work_id}` · `/work/poll` … | 仅 `self_hosted`，见 [[self-hosted-environment]] |

> 新账号无预置默认环境，需先 `POST /environments` 创建。若 `GET /environments` 返回空数组，检查 PAT 是否具备目标工作区权限。

### 创建请求体（`POST /environments`）

| 字段 | 类型 | 必选 | 说明 |
|------|------|------|------|
| `name` | string | **是** | 非空环境名称 |
| `description` | string | 否 | 环境描述 |
| `config` | object | 否 | **省略时默认 `{"type":"cloud"}`**（即无需显式声明也能建云端环境） |
| `metadata` | object | 否 | 省略时为 `{}` |

创建错误码：400 缺 `name` / `config` 或 `metadata` 值不合法 / **`config.setup_script` 不是字符串或长度超过 64 KB**；401 `authentication_error`；403 `permission_error`。

### 可变字段集（`POST /environments/{id}`）

| 字段 | 可改 | 语义 |
|------|------|------|
| `name` / `description` | ✓ | 未传保持不变 |
| `config` | ✓ **但是整体替换** | 官方明确「显式传入 `config` 时，会用请求中的配置**整体替换**已保存的配置」 |
| `metadata` | ✓ | merge-patch：字符串 upsert，`null` 删 key |
| `id` / `type` / `archived_at` / `created_at` / `updated_at` | ✗ | 服务端维护 |

❗ **`config` 是整体替换而非 merge，这是本端点最大的踩坑点**：只想加一个 apt 包却只传 `{"config":{"type":"cloud","packages":{"apt":["jq"]}}}`，会**一并丢掉原有的 `setup_script` 与其余 packages**。正确做法是先 `GET /environments/{id}` 拿到完整 `config`，本地改完再整体回传。

两个官方未记载、不要自行假设的点：

1. **`config` 改动对已在跑 Session 是否生效：`api/environments/update.md` 全文未表态**。本页早前的「仅对新 Session 生效」结论来自叙事文档与类比归档行为（归档页确实写了「已关联的会话不受影响」），**update 页本身不构成依据** [inferred]。沙箱在 Session 启动时根据当时 config 构建，改了也不会重建已运行的容器。
2. **`config.type` 能不能 cloud ↔ self_hosted 互改：无官方说明**。既然 `config` 是整体替换，请求里必然带 `type`，但是否允许变更未记载；依赖此行为前请实测 [inferred]。

### 归档（软删）vs 删除（硬删）

Environment 与 [[session]] 一样**两条移除路径均存在**，但两者差异很大（跨资源对照见 [[api-conventions]]）：

| | `POST /environments/{id}/archive` | `DELETE /environments/{id}` |
|------|------|------|
| 响应 | 200 + **完整 Environment 对象**（`archived_at` 与 `updated_at` 同时写入） | 200 + **墓碑体** `{"id":"env_...","type":"environment_deleted"}` |
| 重复调用 | **幂等，不报错**（官方明写） | 第二次 404 [inferred] |
| 存在依赖时 | ✓ 照常成功 | **409 `invalid_request_error`** |
| 对已关联 Session | **不受影响**（继续跑） | —（根本删不掉） |
| 对新建 Session | **不可再用于创建新会话** | — |
| 事后可 GET | ✓（默认列表不含，需 `include_archived=true`） | ✗ 404 [inferred] |

硬删被拒的确切响应（**409 配的是 `invalid_request_error`，不是 `conflict_error`**）：

```json
{"type":"error","request_id":"...","error":{"type":"invalid_request_error",
 "message":"Environment 'env_019e...' is in use and cannot be deleted: 1 session still reference it. Archive the environment instead."}}
```

→ **工程结论**：删除 Environment 在真实环境里几乎总会失败（任何历史 Session 都算引用，**包括 tool call 引用**）。下线环境的默认动作应直接用 archive；只有创建后从未被引用过的环境才适合硬删。无 unarchive 端点，归档不可逆。

### 响应侧 `packages` 形状

响应中的 `config.packages` 恒带 `"type": "packages"` 判别字段，且**六个包管理器 key 全部返回**——请求里省略的数组回显为 `[]`：

```json
"packages": {"type":"packages","apt":["curl"],"cargo":[],"gem":[],"go":[],"npm":[],"pip":[]}
```

这正是「6 种 vs 3 种」误读的来源：**响应有 6 个 key ≠ 6 个都能装**（见上方 `config.packages` 表）。

### 列表查询参数（`GET /environments`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100，超限 400 |
| `page` | string | — | 上次响应的 `next_page` 游标 |
| `include_archived` | boolean | `false` | 默认**不返回**已归档环境 |
| `created_at[gte]` · `created_at[lte]` | string | — | RFC 3339；非法时间戳 → 400 |

**默认按 ID 降序**；游标分页，不支持 offset；`next_page` 在 `has_more=true` 时等于 `last_id`，否则 `null`。

## 交叉引用

- [[session]] — 基于 Environment 创建运行实例
- [[container-sandbox]] — cloud 容器规格、目录与磁盘回收
- [[self-hosted-environment]] — `self_hosted` 的 Work 队列模型
- [[deployment]] — 引用 Environment 定时运行
- [[api-conventions]] — 错误与 ID 前缀

## 来源

- raw/cloud-agents/environments.md [official-docs] 2026-08-15
- raw/cloud-agents/api/environments/schemas.md [official-docs] 2026-08-15（字段表、packages 请求/响应之分、setup_script 约束）
- raw/cloud-agents/api/environments/create.md [official-docs] 2026-08-15（请求体必填性、config 默认值、错误码）
- raw/cloud-agents/api/environments/list.md [official-docs] 2026-08-15（查询参数、排序、游标语义）
- raw/cloud-agents/api/environments/work/poll.md [official-docs] 2026-08-15（self_hosted 之外调 Work 端点 → 400；worker 用 PAT + 可选 `Worker-ID`）
- raw/cloud-agents/api/environments/work/heartbeat.md [official-docs] 2026-08-15（同上的 self_hosted 门控校验）
- raw/cloud-agents/api/environments/get.md [official-docs] 2026-08-15（单个读取，无查询参数；403 `permission_error`）
- raw/cloud-agents/api/environments/update.md [official-docs] 2026-08-15（可变字段集、**`config` 整体替换**、metadata merge-patch；未表态已运行 Session 影响）
- raw/cloud-agents/api/environments/archive.md [official-docs] 2026-08-15（幂等、归档后不可创建新会话、已关联会话不受影响）
- raw/cloud-agents/api/environments/delete.md [official-docs] 2026-08-15（墓碑体 `environment_deleted`、被 Session 或 tool call 引用 → **409 `invalid_request_error`** 及官方文案）
- raw/cloud-agents/api/environments/work/get.md [official-docs] 2026-08-15（单条 work 读取也带 self_hosted 门控）
- [verified-by-api] 2026-07-21：实测 `config.packages` 支持 apt/pip/npm/**cargo/gem/go** 六种（已被 2026-08-15 官方文档矛盾，见上方 [disputed]）；networking 四字段吻合（当时）
- [verified-by-api] 2026-08-15：`config.networking` 仍完全生效（接受 + 回显 + 不传也回显默认值）；`networking.type` 枚举为 limited/unrestricted/allowed_hosts，且 `allowed_hosts` 被静默归一化为 `limited`；`config.type` 枚举为 cloud/self_hosted；`config.packages` 六种均被接受并**原值持久化回显**（因此「cargo/gem/go 仅为响应侧保留字段」的说法不准确；但它们是否真的执行安装需进入容器验证，本轮未测）；`POST /cloud/environments/{id}/archive` 返 200
