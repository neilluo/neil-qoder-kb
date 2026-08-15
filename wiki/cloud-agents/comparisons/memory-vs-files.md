# 记忆 vs 文件

> [[memory-store]] 与 [[file]] 都能给 Agent 提供数据，但用途相反：Memory 是**跨 Session 持久积累**的知识库，File 是**单次任务的输入上下文/输出产物**。

## 概述

[[memory-store]] 与 [[file]] 都是挂到 [[session]] `resources[]` 的数据来源，但定位相反：Memory 面向**跨 Session 的长期知识**（自动版本、OCC 并发、可被 [[dream]] 整理），File 面向**单次任务的输入与产物**（无版本、纯文本白名单、可预签名下载）。下表先给一句话差异，再给选型建议与组合注意事项。

## 一句话区别

| 维度 | [[memory-store]]（记忆） | [[file]]（文件） |
|------|-------------------------|------------------|
| 目的 | 跨 Session 持久积累知识 | 单次任务的上下文输入 / 产物输出 |
| 生命周期 | 长期持久（显式删除前一直在） | 文件本身持久，但容器磁盘 24h 回收 |
| 结构 | Store→Memory→Version，按 `path` 组织 | 扁平文件，`file_` ID |
| 版本 | 每次变更自动版本快照 + redact | 无版本（新版本=新文件） |
| 写入粒度 | 按 `path` **可就地更新**（`POST /memories/{mid}`），旧内容进版本历史 | **不可更新**，只能重传拿新 `file_` ID |
| 内容类型 | 文本记忆（≤100KB/条） | 仅文本类（MIME/扩展白名单），单请求体 **≈ 5 MB** |
| 读回方式 | `GET` 直接拿 `content` 字符串 | 两步：`GET /content` 拿 JSON 预签名 `url` → 再 GET 该 URL；且需 `downloadable=true` |
| 合规删除 | **可逐版本 `redact`**，保留审计元数据 | 只能整文件 `DELETE`，无部分脱敏 |
| 并发 | `content_sha256` OCC | 无 |
| 挂载 | `resources` 的 `memory_store`（read_write/read_only） | `resources` 的 `file`（或创建后追加） |
| 沙箱路径 | `/data/.qoder/awareness/<path>`（已在 `WORK_DIR=/data` 内） | 默认 `/mnt/session/uploads/<file_id>`（**不在 `/data` 内**，建议显式传 `mount_path` 到 `/data/...`） |
| 自动维护 | 可用 [[dream]] 异步整理（合并/去重） | 无 |

## 何时用哪个

- **本次任务的输入**（要审查的代码、要处理的数据）→ [[file]]
- **本次任务的产出**（报告、patch）→ [[file]]（`downloadable` 者可下载）
- **需要 Agent 跨会话"记住"的偏好/决策/项目知识** → [[memory-store]]
- **记忆积累久了乱了** → 用 [[dream]] 整理（Copy-on-Write，不动原库）

### 2026-08-15 API 补齐后新增的三条选型依据

新增的 Memory 读写 / File 上下载端点文档**没有推翻**上述结论，但给出了三个以前无法判定的分水岭：

1. **频繁改写同一份内容 → 必须用 Memory**。Memory 有 `POST /memories/{mid}` 就地更新 + `content_sha256` 乐观并发（见 [[occ-versioning]]），旧内容自动进版本历史；File **根本没有更新端点**，改一个字也得重传并拿到新 `file_` ID，所有引用处跟着改。
2. **含敏感信息 / 有删除取证要求 → 用 Memory**。只有 Memory 提供 `redact`（逐版本永久清内容、保留审计元数据）；File 只能整个 `DELETE`，删完就没了“曾存在过何时被清除”的记录。反之如果要的是**彻底无痕迹**，File 的硬删更彻底。
3. **单份 ≫ 100 KB 的数据 → 只能用 File**（Memory 单条 `content` 硬上限 100 KB）；**但 File 也只到 ≈ 5 MB 请求体**。两边都装不下的大数据集走 [[github-integration]]，这是新浮现的硬约束——旧页只说 File 适合“大文件”，实际上 5 MB 就到顶。

读回成本也有差：Memory `GET` 直接得到 `content` 字符串；File 要先拿预签名 JSON 再发第二个请求，而且自己上传的文件官方示例里 `downloadable` 为 `false`（见 [[file]] 的 `[inferred]` 注）——**把 File 当“可读写缓存”用是错的**。

## 组合与注意

同一 Session 可同时挂 file + memory_store + github_repository。跨天要保留的中间产物应经 File API 上传（容器磁盘 24h 回收，见 [[container-sandbox]]）。

> ⚠️ 关联 Memory Store 必须走 `resources[]`；旧的顶层 `memory_store_ids` 字段已废弃（2026-08-15 版文档已全无此字段）。

> 2026-08-15：官方示例已统一把挂载路径写到 `/data/` 下（如 `/data/input.txt`、`/data/workspace/<repo>`）。两类资源里只有 Memory 默认就在 `/data` 内，File 默认不在 —— Agent 报「找不到文件」时先查 `mount_path`（见 [[troubleshooting]]）。

## 交叉引用

- [[memory-store]] / [[file]] — 两个实体详情
- [[dream]] — 记忆整理；[[session]] — 资源挂载
- [[github-integration]] — 大仓库/跨天产物的补充；[[container-sandbox]] — 磁盘回收
- [[troubleshooting]] — 「Agent 找不到挂载文件」排查

## 来源

- raw/cloud-agents/memory-stores.md [official-docs] 2026-08-15
- raw/cloud-agents/files.md [official-docs] 2026-08-15
- raw/cloud-agents/dreams.md [official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/schemas.md [official-docs] 2026-08-15
- raw/cloud-agents/api/files/schemas.md [official-docs] 2026-08-15
- raw/cloud-agents/api/memory-stores/update-memory.md [official-docs] 2026-08-15（Memory 可就地更新 + OCC，File 无此能力）
- raw/cloud-agents/api/memory-stores/redact-version.md [official-docs] 2026-08-15（只有 Memory 有逐版本脱敏）
- raw/cloud-agents/api/files/upload.md [official-docs] 2026-08-15（File 单请求体 ≈ 5 MB 上限）
- raw/cloud-agents/api/files/download.md [official-docs] 2026-08-15（两步预签名下载与 downloadable 门控）
