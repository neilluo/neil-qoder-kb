# Skill（领域技能）

> 为 [[agent]] 注入专业知识的领域指令与流程模块；采用「Skill 壳 + 不可变版本快照」两层模型，内容更新 = 追加新版本。

## 概述

Skill（前缀 `skill_`，`type:"skill"`）是「按需激活的专业模块」，区别于对所有任务生效的 Agent `system` 提示词。一个 Skill 可被多个 Agent 共享。当前处于 **M2 门控阶段**（未全量开放，可申请提前开通）。

## 两层版本化模型

| 层 | 承载 | 可变性 |
|------|------|------|
| **Skill 壳** | `id`、`display_title`、`source`、`metadata`、指向最新版的 `latest_version` | 与内容无关的属性 |
| **Skill 版本** | 一份**完整内容快照** | **不可变** |

- 版本号 = 创建时刻的 **epoch 微秒字符串**（如 `"1759178010641129"`），**由服务端生成，不可指定**。
- 更新内容 = `POST /skills/{skill_id}/versions` 追加新版本；旧版本不变，可单独获取/下载/删除。
- 删除最新版本后 `latest_version` **自动回退**到次新版本；全删完为 `null`。
- `SKILL.md` frontmatter 的 `name` 在**所有版本间必须一致**，创建后不可更改。
- `SKILL.md` frontmatter 里的 `version`（如 `1.0.0`）**仅作信息标记**，与服务端版本号无关。

> ⚠️ `PUT /api/v1/cloud/skills/{skill_id}`（更新 Skill）**已废弃**，内容更新改用创建版本接口。

## 包格式与限制

以 `.zip` 或**裸文件树** multipart 上传，必须有**唯一顶级目录**且目录名等于 `SKILL.md` 中的 `name`：

```
my-skill/
├── SKILL.md          # 必需
├── templates/        # 可选
└── examples/         # 可选
```

| 项 | 限制 |
|------|------|
| 包大小 | **≤ 50 MB**（压缩包与解压后总大小**各自** ≤ 50 MB）；超限返回 413 `request_too_large_error` |
| frontmatter `name` | 必填，≤ 64 字符，必须匹配 `^[a-z0-9][a-z0-9_-]*$`；跨版本一致 |
| frontmatter `description` | 必填，≤ 5120 字符 |
| `display_title` | ≤ 255 字符，**创建后不可修改** |
| frontmatter 解析 | 严格 YAML 优先，失败时宽松回退 |

> 历史注：早期文档曾存在「5 MB（schema）vs 10 MB（叙事）」矛盾，**已于 2026-08-15 文档重构后统一为 50 MB**，矛盾解除。

## Skill 对象字段

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` / `type` | string | `skill_` 前缀 / `"skill"` |
| `display_title` | string | 创建时由包名派生，≤255，不可改 |
| `source` | string | `custom`（自建）/ `qoder`（官方） |
| `latest_version` | string \| null | 最新版本号（epoch 微秒字符串）；无版本时 `null` |
| `metadata` | object | 自定义元数据，默认 `{}` |
| `created_at` / `updated_at` | string | 时间戳 |
| ~~`file`~~ / ~~`name`~~ / ~~`description`~~ / ~~`type`（请求体）~~ | — | **已废弃**，改用 `files` |

上传字段统一为 **`files`**（可重复）：传 zip，或传携带相对路径 `filename` 的裸文件树。

版本对象（list-versions / get-version）：`skill_id`、`version`、`created_at`、`directory`（**恒等于** frontmatter `name`）。其中 `content_size`、`content_sha256`、`status`、`updated_at` 已全部**标记废弃**，不要再依赖。

## 绑定到 Agent

通过 Agent 的 `skills[]` 绑定，元素可携带可选 `version`：

| `version` 取值 | 行为 |
|------|------|
| 省略 或 `"latest"` | **动态跟随最新版本** |
| 数字时间戳字符串 | **钉住**该版本；写入时校验版本真实存在，不存在返回 **400** |

```json
{
  "version": 1,
  "skills": [
    {"type": "custom", "skill_id": "skill_019e5d13..."},
    {"type": "custom", "skill_id": "skill_019e5cdc...", "version": "1759178010641129"}
  ]
}
```

更新 Agent 须带 `version` 做 OCC（见 [[occ-versioning]]），且显式传入 `skills` 会**整体替换**。

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/skills` | 创建 Skill（含首个版本，`multipart/form-data`） |
| GET | `/skills` · `/skills/{id}` | 列出 / 获取（单体获取旧有查询参数 `include_content` 已废弃） |
| ~~PUT~~ | ~~`/skills/{id}`~~ | 更新 Skill —— **已废弃** |
| DELETE | `/skills/{id}` | 删除 Skill |
| POST | `/skills/{id}/versions` | **创建版本**（内容更新的正确方式） |
| GET | `/skills/{id}/versions` | 版本列表 |
| GET | `/skills/{id}/versions/{version}` | 获取版本 |
| GET | `/skills/{id}/versions/{version}/content` | 下载版本内容 |
| DELETE | `/skills/{id}/versions/{version}` | 删除版本 |

Skill 接口的 `Authorization` 头官方写作 **`Bearer <PAT 或 SAT>`**（两类令牌均被接受；SAT 获取方式仍未文档化，见 [[api-conventions]]）。创建 Skill 可能返回 **429 `rate_limit_error`**（上传频率过高）。

### 单体获取的唯一增量：`include_content` 已废弃

`GET /skills/{skill_id}` 只有一个查询参数，且已打上废弃标记：

| 参数 | 行为 | 替代 |
|------|------|------|
| ~~`include_content=true`~~ | 在 `content` 字段返回 **base64 编码**的 Skill 内容（同时返回 `content_encoding:"base64"`） | `GET /skills/{id}/versions/{version}/content`（直回 zip 二进制流） |

即「拿内容」有两条历史路径，**编码方式完全不同**：旧路径是 JSON 内嵌 base64、新路径是原生 zip 字节流。新集成应只用后者。Skill 对象上的 `description`、`content`、`content_encoding` 三个字段**均已标废弃**（`description` 的替代是版本对象上的 `description`，由各版本 `SKILL.md` frontmatter 维护）。单体获取错误码仅 401 / 404。

### 已废弃 `PUT /skills/{skill_id}` 的可变字段集（升级旧集成必读）

方法是 **PUT（不是 POST/PATCH）**，**仅支持 JSON 请求体**（传 multipart 直接 400）。整个端点及其**每一个请求字段**都已打上废弃标记：

| 字段 | 可否改 | 实际行为 |
|------|------|------|
| `name` | ❌ | 名称**跳版本不可变**：传入与当前不同的 `name` → **400**；等于当前值时为 no-op（不报错也不生效） |
| `description` | ✅（将下线） | 只改 Skill 壳的描述；替代路径是把描述写在每个版本的 `SKILL.md` frontmatter 里 |
| `metadata` | ✅（将下线） | ⚠️ **整体替换**当前存储的元数据对象，**不是补丁**（与 [[memory-store]] 的 `metadata` upsert/null-删-key 语义相反）；且官方注明「替代：暂无，后续版本移除」 |
| `content` + `content_encoding` | ⚠️ | 只接受 **base64 编码的 zip** 且 `content_encoding` 必须为 `"base64"`；**纯文本 `content` 已下线，传入直接 400**。即使走通，服务端**仍是内部创建一个新版本而非原地覆盖**，`latest_version` 会改指新版 |
| `display_title` | ❌ | 请求体里根本没这个字段（创建后不可改） |
| `latest_version` / `source` | ❌ | 服务端控制，无可传入口 |

只改元数据时**不会**产生新版本，只刷新 `updated_at`；未传的字段保持原值。错误码：400（用 multipart / 改名 / 纯文本 content / zip 内 `SKILL.md` 的 `name` 与既有不一致）、401、404、**409 `conflict_error` 乐观锁冲突**。

> 意外发现：这个已废弃的端点**存在 OCC（409 乐观锁冲突），但请求体与请求头里都没有任何可传版本号 / `If-Match` 的入口**（对比 [[agent]] 更新需显式带 `version`）。推测服务端用了内部隐式版本号，并发两个 PUT 时一个会拿 409且**客户端无法预先避免，只能重试** `[inferred]`（见 [[occ-versioning]]）。

**`version` 语义盘点（共两种，`update` 没有引入第三种）**：

| 位置 | 接受的取值 |
|------|------|
| Agent 绑定处 `skills[].version` | 省略 / `"latest"` / 数字时间戳字符串 |
| 版本 URL 路径参数 `{version}` | **仅数字时间戳**，`latest` → 400 |
| `PUT /skills/{id}` | **无 `version` 路径参数、无 `version` 请求字段** —— 不存在第三种语义；它只会隐式新建版本 |

### 版本接口契约

**创建版本** `POST /skills/{skill_id}/versions`：

| 项 | 值 |
|------|------|
| 编码 | `multipart/form-data`（`curl -F` 自动设置，**无需手动指定** `Content-Type`） |
| 表单字段 | `files`（**必填**，可重复）：单个 `.zip` 或裸文件树；格式/校验规则与创建 Skill **完全相同** |
| 语义 | 每个版本是**完整内容快照，不是增量** |
| 成功码 | **201 Created**（注：其余版本接口均为 200） |
| 副作用 | `latest_version` 指向新版本，Skill 的 `updated_at` 刷新 |

版本号**完全由服务端生成**（创建时刻的 epoch 微秒字符串），请求体里**没有任何可传版本号的字段**：既不是自增整数，也不是语义化版本。想要语义版本号只能写在 `SKILL.md` frontmatter 的 `version` 里作信息标记。

创建版本错误码：

| HTTP | type | 触发条件 |
|------|------|---------|
| 400 | `invalid_request_error` | 包结构非法 / `SKILL.md` 缺失或 frontmatter 非法 / **解压后超 50 MB** |
| 400 | `invalid_request_error` | **新版本 `name` 与既有 `name` 不一致** |
| 401 | `authentication_error` | 缺少或无效的认证令牌 |
| 404 | `not_found_error` | Skill 不存在或已删除 |
| 413 | `request_too_large_error` | **压缩包超 50 MB** |
| 429 | `rate_limit_error` | 触发限流或配额限制 |

> 一致性核对（与本页旧结论）：新增的 create-version 文档**完全印证**本页已有的两条——“50 MB 上限（压缩包 413 / 解压后 400 各自计算）” 与 “`POST /skills/{id}/versions` 取代已废弃的 `PUT`”，**无矛盾**。

**读取与删除版本**：

| 操作 | 方法 + 路径 | 响应 |
|------|------------|------|
| 列表 | `GET /skills/{id}/versions` | `{data, has_more, next_page}`，按 `version` **降序**（最新在前） |
| 单版本 | `GET /skills/{id}/versions/{version}` | Skill version 对象 JSON |
| 内容下载 | `GET /skills/{id}/versions/{version}/content` | **zip 二进制流，不是 JSON** |
| 删除 | `DELETE /skills/{id}/versions/{version}` | `{"id":"<版本号>","type":"skill_version_deleted"}`（`id` 是版本号而非 `skillver_` ID） |

- **`{version}` 路径参数只接受数字时间戳**：传 `latest` 或任何非数字一律 **400 `invalid_request_error`**。注意这与 Agent 绑定处的语义**恰好相反**——`skills[].version` 接受 `"latest"`，但版本 URL 不接受。想拿最新版内容得先读 Skill 的 `latest_version` 再拼 URL。
- `get-version` / `get-version-content` / `delete-version` 三者的 404 条件一致：Skill 不存在，或该版本不存在 / 已删除；**重复删除同一版本返回 404**（非幂等 204）。

**内容下载响应头**（`/content`）：`Content-Type: application/zip`、`Content-Disposition: attachment; filename="..."`、`Content-Length`。返回的是**原始 zip 包，不是解析后的 `SKILL.md`**；zip 内带 `<name>/` 顶级目录（即该版本的 skill name），与上传时要求的包结构同构——因此 `download → 修改 → POST versions` 可直接闭环。

### 版本列表查询参数（`GET /skills/{id}/versions`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | **最大 1000** |
| `page` | string | — | 向后翻页游标（上页 `next_page`） |

⚠️ `limit` 上限 **1000** 是本页已知接口中的异数：`GET /skills` 与其他资源列表都是 **100**。版本列表也**只有 `page` 游标**（无 `after_id`/`before_id`，无双向翻页）。

### 列表查询参数（`GET /skills`）

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `limit` | integer | 20 | 1–100，超限 400 |
| `page` | string | — | 向后翻页游标（上页 `next_page`） |
| `source` | string | — | `custom` 或 `qoder`；非法值 → 400 |
| `display_title` | string | — | 按展示标题**前缀**搜索，不区分大小写 |
| ~~`name`~~ | string | — | 已废弃，旧别名 → 用 `display_title` |
| ~~`after_id`~~ / ~~`before_id`~~ | string | — | 已废弃 → 用 `page` |

同时传入 `page`、`before_id`、`after_id` 中多个 → 400。响应信封中的 **`first_id` / `last_id` 已标废弃**，翻页请只用 `has_more` + `next_page`（这是 Skill 列表与其他资源列表的**差异点**）。

## 删除语义：只有硬删，没有 archive

`DELETE /api/v1/cloud/skills/{skill_id}` → `{"id":"skill_…","type":"skill_deleted"}`。

- **无归档路径**：官方文档全量镜像下 Skill **没有 `archive` 端点、对象上也没有 `archived_at` / `status` 字段**（对比 [[memory-store]] 与 [[vault]] 均为 archive + delete 双轨）。想「先停用、保留审计痕迹」在 Skill 上做不到。
- **硬删且级联**：删 Skill = 连同其**全部版本**一起删，不会因为还有版本而报 409。需要只摸除某一版时用 `DELETE /skills/{id}/versions/{version}`。
- **不可逆**：无 undelete 端点；且因为版本号是服务端生成的 epoch 微秒，重建后旧版本号无法重现——所有**钉住旧版本号的 Agent 绑定会永久失效**。备份手段只有删之前先 `GET /skills/{id}/versions/{v}/content` 把 zip 拉下来。
- 错误码仅 **401 / 404**（Skill 不存在或不再可访问），重复删除同一 Skill 应为 404、非幂等 204 `[inferred]`（与已确认的版本删除行为一致）。

### 删除正被 Agent `skills[]` 绑定的 Skill 会怎样

**官方文档未记载**。delete 页错误码表只有 401 / 404：**既无 409「仍被 Agent 引用」，也没有任何级联清理 Agent `skills[]` 的说明**。对比 [[file]] 的 `DELETE /files/{id}` 明列 409 `conflict_error`「文件仍被活跃资源引用」——Skill 没有这条保护。

推断：删除**不做反向引用检查**，Agent 的 `skills[]` 会留下指向已不存在 Skill 的悬空引用 `[inferred]`。一个可供交叉判断的线索：Agent 写入时的校验是**写时校验**（钉住不存在的版本 → 400），因此悬空引用很可能**直到下一次更新该 Agent（整体替换 `skills`）或 Session 启动加载时才爆出**。安全做法：删 Skill 前先把引用它的 Agent 的 `skills[]` 改干净。

## 常见问题

- **一个 Agent 能绑多少个 Skill？** **硬上限 20 个**——`api/agents/create.md` 错误码表明确「`skills` 数量超过 20 个上限」返回 400 `invalid_request_error`。（修正：本页旧结论「无硬性限制，建议 ≤10」不准确；≤10 仅作行为可预测性的工程建议，20 才是服务端硬限制。）
- **升级旧集成？** 把 `PUT /skills/{id}` 换成 `POST /skills/{id}/versions`；不要再读版本对象的 `content_sha256`/`content_size`/`status`，也不要再用 `GET /skills/{id}?include_content=true` 拿内容。
- **能把 Skill “停用”而不删吗？** 不能——Skill 无 archive 端点、无状态字段。变通做法是把引用它的 Agent 的 `skills[]` 移除（Skill 壳保留）。

## 交叉引用

- [[agent]] — 通过 `skills[]` 绑定（删 Skill 不会级联清理这里）
- [[tools]] — 工具是"能做什么"，Skill 是"怎么做得专业"
- [[tools-vs-skills]] — 工具与技能的区别与选型
- [[cli-skill]] / [[qw-skill]] — QoderCLI / QoderWork 的 Skill（跨产品对照）
- [[memory-store]] — 对比：metadata 为补丁语义、且有 archive 软删
- [[vault]] — 对比：archive + delete 双轨
- [[file]] — 对比：删除有 409 引用保护，Skill 没有
- [[occ-versioning]] — 废弃 PUT 端点的 409 乐观锁无可传版本入口
- [[api-conventions]] — ID 前缀与错误约定

## 来源

- raw/cloud-agents/skills.md [official-docs] 2026-08-15
- raw/cloud-agents/api/skills/schemas.md [official-docs] 2026-08-15（Skill / 版本对象字段、废弃标记）
- raw/cloud-agents/api/skills/create.md [official-docs] 2026-08-15（multipart `files`、frontmatter 约束、413/429）
- raw/cloud-agents/api/skills/list.md [official-docs] 2026-08-15（查询参数、废弃别名、first_id/last_id 废弃）
- raw/cloud-agents/api/agents/create.md [official-docs] 2026-08-15（`skills` 数量上限 20）
- raw/cloud-agents/api/skills/create-version.md [official-docs] 2026-08-15（multipart `files`、完整快照语义、201、name 跳版本不一致 400、413/400 各算 50 MB）
- raw/cloud-agents/api/skills/get-version.md [official-docs] 2026-08-15（版本路径参数仅接受数字时间戳，`latest` → 400）
- raw/cloud-agents/api/skills/get-version-content.md [official-docs] 2026-08-15（zip 二进制流、application/zip 与 Content-Disposition、包内顶级目录）
- raw/cloud-agents/api/skills/list-versions.md [official-docs] 2026-08-15（limit 最大 1000、version 降序、next_page 游标、废弃字段）
- raw/cloud-agents/api/skills/delete-version.md [official-docs] 2026-08-15（skill_version_deleted 信封、latest_version 回退、重复删除 404）
- raw/cloud-agents/api/skills/get.md [official-docs] 2026-08-15（`include_content` 查询参数已废弃、description/content/content_encoding 字段废弃）
- raw/cloud-agents/api/skills/update.md [official-docs] 2026-08-15（PUT + 仅 JSON、name 不可改 400、metadata 整体替换、纯文本 content 已下线 400、content 内部转新版本、409 乐观锁冲突）
- raw/cloud-agents/api/skills/delete.md [official-docs] 2026-08-15（skill_deleted 信封、级联删全部版本、无 archive、错误码无引用冲突 409）
