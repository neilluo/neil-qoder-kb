# File（文件上传/挂载/下载）

> 上传文本类文件为 Agent 提供上下文，并下载 Agent 产出的文件。文件先上传获得 `file_` ID，再作为资源挂载到 [[session]]。

## 概述

Files API 让你向 Session 提供文件上下文（代码、配置、参考文档）或取回产出。ID 前缀 `file_`，`type:"file"`。

## File 对象字段

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` / `type` | string | `file_` 前缀 / `"file"` |
| `filename` | string | 存储后的文件名 |
| `size_bytes` | integer | 文件大小 |
| `mime_type` | string | 上传提供或按文件名检测 |
| `downloadable` | boolean | 是否可经 `/content` 下载 |
| `scope` | object\|null | 关联资源 scope，如 `{"id":"sess_...","type":"session"}` |
| `metadata` | object | 自定义元数据，默认 `{}` |
| `created_at` | string | UTC |

## 上传约束（仅文本类）

`POST /api/v1/cloud/files`，**必须** `Content-Type: multipart/form-data`（不是预签名直传——预签名只用在**下载**侧）。成功返回 **200 OK** + File 对象。

- **MIME**：任意 `text/*` + `application/json`/`xml`/`javascript`/`x-yaml`/`x-toml`
- **扩展名**：`.txt/.md/.csv/.json/.yaml/.py/.go/.rs/.java/.js/.ts/.sh/.sql/.svg` 等大量代码/配置扩展；以及无扩展名 `dockerfile`/`makefile`/`gemfile` 等
- **表单字段**：`file`（必填）、`name`（清理后 1–255 byte，不能是 `.`/`..`）、`metadata`（JSON 字符串，原始 ≤8 KB）
- **大小上限**：multipart 请求体约 **5 MB**（文件内容 + 表单开销）。⚠️ 超限返回 **400 `invalid_request_error`** 而非 413——与 [[skill]] 上传超 50 MB 回 413 的习惯不同
- **文件名清理**：服务端对 `name` 取 basename，并将路径分隔符、空字节替换为 `_`

> **「仅文本类」在 2026-08-15 文档重构后仍然成立**，且措辞更硬：上传页明写「二进制文档、图片、音视频和**压缩包会被拒绝**」。本页旧结论无需修正。对比：[[skill]] 的 `.zip` 上传走的是另一套端点，不走 Files API。

### 与 forward 批量流程的两处矛盾 `[disputed]`

`raw/cloud-agents/api/forward/batches/create.md` 的上传示例与本页契约对不上，**两说并存**，未实测前建议以 forward 页为准做实现：

| 点 | Files 端点文档（upload.md / schemas.md） | forward 批量文档 |
|------|------|------|
| `purpose` 表单字段 | **未出现**于上传表单字段表（只有 `file`/`name`/`metadata`） | 示例带 `-F "purpose=session_resource"`，且注明「必须为 `session_resource`，否则后续下载可能失败」 |
| `.jsonl` 可否上传 | 扩展名白名单有 `.json` 但**无 `.jsonl`**，MIME 白名单也无 `application/x-ndjson`；按字面应该 400 | 直接 `-F "file=@batch_input.jsonl"` 作为 Batch 输入 |

合理推测 `[inferred]`：`purpose` 是未入文档的存活字段（且似与 `downloadable` 相关），`.jsonl` 可能因 MIME 探测到 `text/*` 而放行。上传 `.jsonl` 报 400 时的变通：改名为 `.json` 或显式指定 `text/plain`。

## 下载

`GET /files/{id}/content` **不直接回二进制、也不发 302 重定向**，而是返回一个 JSON 预签名链接：

```json
{ "url": "https://storage.qoder.com/files/...", "expires_at": "2026-05-18T16:34:52Z" }
```

客户端必须**两步走**：先解析 JSON 取 `url`，再对该 URL 发 GET（`curl -O` 一步到位拿到的只会是这串 JSON）。`expires_at`（RFC 3339）过后需重新请求下载 URL。对比 [[skill]] 的 `/versions/{v}/content` 直回 `application/zip` 二进制流——同名 `/content` 端点在两个资源上语义完全不同，容易踩坑。

下载错误码：

| HTTP | type | 触发条件 |
|------|------|---------|
| 403 | `permission_error` | `downloadable=false`，文件不可经 `/content` 下载 |
| 404 | `not_found_error` | 指定 ID 的文件不存在 |
| 409 | `conflict_error` | 文件存在但**状态不是 `ready`** |
| 410 | `not_found_error` | 文件处于 **`deleted` 状态** |

> 409/410 暴露了一个**隐式状态机**（至少含 `ready` 与 `deleted`），但 File 对象字段表里**没有 `status` 字段**可读——即无法预先判断文件是否 ready，只能试下载后接 409 重试 `[inferred]`。大文件或 Agent 刚产出的文件遇 409 建议退避重试。

> 官方 upload 示例响应中上传件的 `downloadable` 为 **`false`**，推测自己上传的文件默认**不能再下载回去** `[inferred]`（官文未明确声明默认值，也未给出把它改成 `true` 的参数）。`downloadable=true` 主要出现在 Agent 产出的文件上。若业务上依赖“上传后取回”，请先实测。

## 删除：唯一带引用保护的资源

`DELETE /api/v1/cloud/files/{file_id}` → `{"id":"file_…","type":"file_deleted"}`。File **无 archive 端点**（对比 [[memory-store]] / [[vault]] 的 archive+delete 双轨），只有这一条移除路径。

| HTTP | type | 触发条件 |
|------|------|---------|
| 401 | `authentication_error` | 缺少或无效的认证令牌 |
| 404 | `not_found_error` | 文件不存在 |
| **409** | **`conflict_error`** | **文件仍被活跃资源引用** |

✅ 这条 409 把本页旧有的「仍被活跃 Session 引用的文件无法删除」从叙述描述**升为硬错误码事实**：删一个正作为 Session `resources` 挂载的 File 会报 **409 `conflict_error`**，不会静默级联、也不会留悬空引用。正确做法是先结束 / 清理引用它的 Session，再删文件。

> **这是本批四个附属资源中唯一有引用保护的**。[[skill]]（被 Agent `skills[]` 绑定）、[[memory-store]]（被 Session `resources` 挂载）、[[vault]]（被 Session `vault_ids` 引用）的 delete 页错误码表**全部只有 401/404，无引用冲突 409** → 那三个推断为不做引用检查 `[inferred]`。不要把“Files 会报 409”的经验往其它资源上推广。

### 删除后的状态：404 还是 410？取决于你调哪个端点

同一个已删文件，两个读接口的报错不一致，这是个真存在的坑：

| 请求 | 已删文件的响应 |
|------|------|
| `GET /files/{id}`（元数据） | **404 `not_found_error`**——get 页明写「`deleted` 状态的文件不会通过该接口返回」，与“从未存在”不可区分 |
| `GET /files/{id}/content`（下载） | **410 `not_found_error`**（type 仍是 `not_found_error`，但状态码是 410） |

推论 `[inferred]`：DELETE 实际是**把文件标记为 `deleted` 状态**，而不是立即物理消失（否则 `/content` 无法区分 410 与 404）。元数据接口把这个中间状态**伪装成 404**，对外表现为硬删。工程含义：想区分“文件曾经存在但被删”与“文件 ID 写错了”，**只能靠 `/content` 的 410 去判，元数据接口区分不出来**；也意味着删除后能否恢复、`deleted` 对象留存多久均未文档化（官方无 undelete 端点）。

### 元数据获取（`GET /files/{id}`）与 `/content` 的分工

| | `GET /files/{id}` | `GET /files/{id}/content` |
|------|------|------|
| 返回 | File 对象 JSON（含 `downloadable`、`scope`、`size_bytes`、`mime_type`） | `{url, expires_at}` **预签名 JSON**，不是二进制也不是 302 |
| 查询参数 | **无**（无 `include=`、无展开项，也拿不到内容） | 无 |
| `downloadable=false` 时 | **照常返回元数据（无 403）** | **403 `permission_error`** |
| 已删文件 | 404 | 410 |
| 非 `ready` 状态 | 错误码表未列 409，推测能读到元数据 `[inferred]` | 409 `conflict_error` |

分工就是：**元数据接口只回形状与可否下载的判据，真正取数据得走 `/content` 的两步预签名流程**。它们的字段集与错误语义完全不同，不要拿元数据 200 当作“肯定能下载”的保证——得先看 `downloadable` 字段。

## 挂载到 Session

创建 Session 时在 `resources[]` 传 `{type:"file", file_id, mount_path?}`（省略时默认 `/mnt/session/uploads/<file_id>`）；创建后追加用 `POST /sessions/{id}/resources`（追加仅支持 file）。文件在显式 `DELETE` 前一直保留；仍被活跃 Session 引用的文件无法删除。

> 2026-08-15：官方示例已统一把 `mount_path` 显式写到 **`/data/` 下**（如 `/data/input.txt`、`/data/workspace/<repo>`），与沙箱 `WORK_DIR=/data` 一致（见 [[container-sandbox]]）。默认值 `/mnt/session/uploads/<file_id>` 不在 `/data` 内，**建议始终显式传 `mount_path`**，否则 Agent 用相对路径可能找不到文件。

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/files` | 上传（`multipart/form-data`；≤约 5 MB，超限 400） |
| GET | `/files` · `/files/{id}` | 列出（可按 `scope_id` 过滤）/ 获取元信息（无查询参数；`deleted` 不返回，报 404） |
| GET | `/files/{id}/content` | 取预签名下载链接（JSON，非二进制） |
| DELETE | `/files/{id}` | 删除（**仍被活跃资源引用 → 409 `conflict_error`**；无 archive） |

上传错误码：**400 `invalid_request_error`**（缺 `file` / multipart 表单非法 / 文件类型不支持 / `name` 非法 / `metadata` 非法 / 请求体过大——六种原因共用同一个码，靠 `message` 区分）、401 `authentication_error`、**500 `api_error`**（文件存储后端不可用，可重试）。

### 列表查询参数（`GET /files`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100，超限 400 |
| `page` | string | — | Claude 风格向后游标，**等价于 `after_id`** |
| `after_id` / `before_id` | string | — | 向后 / 向前翻页；与 `page` 三者**互斥**（同传多个 → 400） |
| `name` | string | — | 按文件名**前缀**搜索，不区分大小写 |
| `scope_id` | string | — | 按资源 scope 过滤，**目前仅为 Session ID** |

结果按 `created_at` + `id` 排序。遍历套路：`has_more=true` 时用 `page=<next_page>` 往后翻；用 `before_id=<first_id>` 往前翻。

## 交叉引用

- [[session]] — 通过 resource 挂载文件（挂载中的文件删不掉，报 409）
- [[skill]] — 对照：Skill 包可传 zip 且 `/content` 直回二进制，Files API 两者都不行；且 Skill 删除无引用保护
- [[memory-store]] — 对比：有 archive 软删，但删除不做引用检查
- [[vault]] — 对比：archive + delete 双轨，删除也无 409 引用保护
- [[github-integration]] — 大仓库/跨天产物的补充手段
- [[forward-batch]] — JSONL 输入/输出文件（`purpose=session_resource`）
- [[memory-vs-files]] — 文件 vs 记忆存储选型
- [[container-sandbox]] — 磁盘 24h 回收（跨天产物须上传）

## 来源

- raw/cloud-agents/files.md [official-docs] 2026-08-15
- raw/cloud-agents/api/files/schemas.md [official-docs] 2026-08-15（File 对象字段、MIME/扩展名白名单、表单字段约束）
- raw/cloud-agents/api/files/list.md [official-docs] 2026-08-15（查询参数、游标互斥、排序与双向翻页）
- raw/cloud-agents/api/files/upload.md [official-docs] 2026-08-15（multipart 必选、约 5 MB 请求体上限且超限回 400、二进制/图片/压缩包被拒、name 清理规则、500 api_error）
- raw/cloud-agents/api/files/download.md [official-docs] 2026-08-15（返回 JSON 预签名链接而非二进制/重定向、expires_at、403/409/410 错误码）
- raw/cloud-agents/api/forward/batches/create.md [official-docs] 2026-08-15（`purpose=session_resource` 与 `.jsonl` 上传，与上传白名单矛盾，见本页 [disputed]）
- raw/cloud-agents/api/files/get.md [official-docs] 2026-08-15（无查询参数、`deleted` 文件不返回直接 404、无 403）
- raw/cloud-agents/api/files/delete.md [official-docs] 2026-08-15（file_deleted 信封、**409 conflict_error 仍被活跃资源引用**、无 archive 端点）
