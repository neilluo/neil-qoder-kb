# 操作日志

## [2026-08-15] verify | 7 项遗留待澄清的 API 实测 ✅

- 触发：用户提供 PAT，要求对上轮列出的 7 项“文档本身给不出答案”的争议逐项实测
- 范围：只打 `https://api.qoder.com/api/v1`，以**响应体事实**为准。测试产物已全部清理（见末尾）

### 七项结论

| # | 争议 | 实测结论 |
|---|------|---------|
| 1 | Webhook HMAC 是否仍生效 | **部分定案**：签名基础设施是活的——secret 仍下发、有 `signing_secret_version`、服务端在统计 `consecutive_fail`；但**签名头名/算法本环境无法验证**（无投递记录端点 + 外部接收端被企业网络拦截） |
| 2 | `config.networking` 是能力还是文档下线 | **定案：文档下线，能力完好**。不仅接受回显，**不传也会回显默认值**（常驻字段） |
| 3 | `memory_store_ids` 是否真废弃 | **定案：400 硬拒** `Field 'memory_store_ids' is not supported.` |
| 4 | `managed_tool_config.enabled_tools` 是否存在 | **定案：真存在且受严格枚举校验**，支持集恰好 3 个（create/list/delete_forward_schedule）——**无 update、无 get** |
| 5 | Forward 分页口径 | **定案：存在四种不同信封**，不是一种 |
| 6 | SAT 是否存在及有无置换端点 | **部分定案**：网关层确存 apikey 凭据体系（错误文案 `invalid apikey`），但交换端点不在 `/cloud/*` 与 `/forward/*` 内，**用 PAT 无法探测**（原因见下“最大的方法论教训”） |
| 7 | Canvas / Tracker 是否已下线 | **两个都不是下线**：Canvas 是 **Desktop 能力被误归给 CLI**（根因：`~/.qoder/` 是 Desktop 与 CLI 共享家目录）；Tracker 是**官方改名为 `Task*`**，所以 grep `tracker` 必然零命中 |

### 比七项结论本身更重要的：文档写错了一个基础契约

`api/conventions/errors.md` 声称 401 返 `{"error":{"type":"authentication_error",...}}`，
还给了复现命令。**原样跑那条命令，得到的是形状完全不同的东西**：

```json
{ "code": "TOKEN_INVALID", "message": "invalid pt-token", "timestamp": "..." }
```

无 `error` 包裹、无 `type`、无 `request_id`，`authentication_error` 这个值**从未出现过**。
任何 `resp.error.type === 'authentication_error'` 式的错误处理都会在 401 上抛空指针。

还发现一个文档未列的错误类型：**501 `feature_not_available`**，且信封带两个额外字段
`feature` / `available_from`。触发它的 `POST /cloud/vaults/{id}` 是个**文档完全未收录的已注册端点**。

### 最大的方法论教训：我自己的探测判别器一开始是错的

我先发现“纯文本 404 = 路由不存在，JSON 错误 = 路由存在”，就拿它去探 SAT 端点，
结果 10 个候选路径里 9 个都返 401，差点当成“全部存在”。
**加了对照组才发现错了**：`POST /api/v1/zzz`、`/api/v1/a/b/c/d/e` 这种编造路径同样返 401
—— `/api/v1/*` 是个兼容一切的网关，只有 `/cloud/*` 与 `/forward/*` 会被路由到 Cloud Agents。

后面每一项实测都先立对照组，而这直接改写了两个结论：
- 测 `enabled_tools` 时先传编造字段 → 发现 **Forward Template 会静默丢弃未知字段（201）**
  → 所以“创建成功”证明不了字段存在，必须看回显（而 Managed Session 侧是严格 400，两边不一致）
- 测事件目录时先传编造事件名 → 确认服务端**真的在校验**（400 `Unknown event type`）
  → “能订阅成功”才成为正向证据

### 带来的意外收获：Webhook 事件目录比文档多 9 个

被 2026-08-15 文档删除的 7 个事件（outcome_evaluation ×2、vault.* ×3、vault_credential.* ×2）
**全部仍可订阅** → 定案为“文档收敛为子集”而非能力下线。
另发现 9 个未文档化但可订阅的事件，其中 **`session.status_run_failed` 最重要**：
官方目录只有 `run_started` 而没有失败态，**只按文档接入会永远收不到运行失败通知**。

### 实测推翻了 subagent 的三条 `[inferred]`

这三条全部属于同一种错误模式——**从“文档没写”推“不存在/不会发生”**：

| 原推断 | 实测 |
|--------|------|
| Vault 重复归档幂等（“错误码表无 409”） | **409 `invalid_request_error`**，不幂等；“三方不一致”收敛为两方 |
| Agent 的 `multiagent` 创建后不可改（“update 请求体表未列”） | **可改**。400 是语义校验（`requires tools to include...` → `must contain at least one entry`），全程无“字段不支持” |
| `forward/vaults/delete.md` 里的 501 是复粘残留/文档 bug | **不是 bug**，501 `vault_update` 是实存错误形态 |

→ 结论：**官方错误码表不完全**，此类“从缺失推存在”的 `[inferred]` 应一律视为低可信度。

### 又一条：归档 Template 会弄坏它名下 Session 的单条 GET

带对照组验证：用归档 Template 建 Session 返 **404 “template not found”**（不是 409），
同一 identity 用活跃 Template 返 200。更阴的是：归档后 `GET /forward/sessions/{sid}`
返 404 `template_not_found`，但该 Session **仍在列表里**（`idle`），而 `archive` 仍返 200
—— 官文说归档「不会修改已存在的 Session」严格讲没错，**但它们从此读不出来了**。

### 顺手修了两个自己的遗留缺陷

**1. curation 规则又错了一次，raw 349 → 488。**
上一轮把规则从白名单改成黑名单（跳 get/update/delete/archive），并声称“已逐页核实
无一页具唯一语义”—— **本轮实测直接证伪了这个声称**：`DELETE /forward/templates/{id}`
返 405，`archive` 才是唯一移除路径；且 vaults/sessions/environments/memory-stores 同时有
 delete 和 archive，硬删 vs 软删的差异本身就是关键知识。
已**彻底去掉动词级筛选**（仅留 `events/` 限时活动页），补回 58 页，
并在 `sync-docs.sh` 与 SCHEMA.md 里写下“不要再引入任何形式的动词级筛选”。
这 58 页由 3 个互斥白名单的并行 Job 编译完毕。

**2. lint 的 P2 规则自己有漏检**（由一个 subagent 发现并上报）。
旧正则要求 `.md` 紧接 `+`，被 `raw/a.md（注释）+ b.md` 这种写法绕过；
花括号式 `raw/a/{x,y}.md` 也没抓。修后拓到 4 处真实缩写（原报 0），已全部展开。

### 测试产物清理

20 个 webhook 端点（DELETE 204）、各类测试 template/environment/vault/memory-store/agent/
forward-session 均已归档、测试 identity 已删。终检：七类资源列表**零残留**。
PAT 未写入仓库任何文件。

### 最终状态

- raw 488 页（+58），**raw → wiki 覆盖率 488/488 = 100%**
- **lint 9 维全零**（199 个内容页）
- 7 项中 **5 项完全定案、2 项部分定案**（T1 签名头、T6 SAT 交换端点——均因环境限制而非方法问题）

## [2026-08-15] ingest | curation 规则写反了：补回 81 个被误杀的 API 端点 ✅

- 触发：上一条把覆盖率做到 349/349 后，继续审计“**被跳过的 145 页里有没有不该跳的**”
- 结论：有，而且很多。**原规则是反着写的**——白名单式只保留
  `schemas`/`overview`/`create`/`list`，于是把大批**语义唯一的动作与子资源端点**误杀了

### 被误杀的都是什么（不是可有可无的东西）

| 领域 | 被误杀的端点 | 为何重要 |
|------|--------------|---------|
| Session 事件流 | `stream-events`、`send-event`、`list-events` | **SSE 主交互链路**，还赶上 08-24 破坏性变更 |
| 资源挂载 | `add/list/get/update/delete-resource` | `resources` 是**取代 `memory_store_ids`** 的官方方案 |
| 多 Agent 线程 | `*-thread*` 5 个 | Coordinator/Child 的实际读写入口 |
| 自托管队列 | `work/{poll,ack,heartbeat,stop,stats,update-metadata}` | 私有化部署 worker 的**全部协议** |
| 文件 | `files/{upload,download}` | 这是文件功能的全部入口 |
| Memory | `*-memory` 5 个 + `redact-version` | 读写与**脱敏合规** |
| Skill | `*-version` 5 个 | 版本管理 |
| Vault | `*-credential` 5 个 | 凭据 CRUD |
| Forward | 渠道配对、`identities/effective`、定时控制、用量、`templates/clone` 等 33 个 | 交付层的实际操作面 |

### 修正

规则从**白名单式改为黑名单式**：只跳 `get`/`update`/`delete`/`archive` 四类
纯单体 CRUD 动词页（对象形状已在 `schemas.md`、方法语义已在 `conventions/*`）。
已在 `sync-docs.sh` 里写下“不要再改回白名单式筛选”的教训注释。

- raw：349 → **430 页**（+81）；跳过从 145 降到 **64**（= 58 个纯 CRUD 动词 + 6 个限时活动页）
- 已逐页核实：剩下 64 页**无一页具有唯一语义**

### 执行：4 个并行 Job（文件白名单互斥）+ 1 个收尾 Job

关键做法：四个 Job 全在 `wiki/cloud-agents/` **同一命名空间**内并行，靠的不是目录隔离
而是**逐文件白名单互斥** —— 实测可行，无写冲突。

### 高价值新事实（只列能直接改写代码的）

1. **`resources` 的 3 个 type 中只有 `file` 能运行中追加**；`memory_store`/`github_repository`
   必须创建时挂载（`POST /resources` 传其他值直接 400）
2. **SSE 续传只有 `Last-Event-ID` 请求头一种传法**，stream 端点**无任何游标查询参数**
   → 建连前的事件只能走 `Last-Event-ID` 或改用 `GET /events` JSON 分页
3. **Work 队列的 `ack` 无法上报成败**（无请求体、无 nack/fail 端点），成功与失败
   同归 `stopped` 终态；`block_ms` 上限竟只有 **999ms**；未 ack 重投窗默认 **5000ms**
4. **`redact` 是就地不可撤销、粒度为整条 version**，且**只清历史快照不动当前内容**
   → 彻底清一条误写的密钥需两步，漏一个历史版本仍可取回
5. **Vault 密文不是返回 null 或遮罩串，而是整个键在响应里缺席**→ 写入后无读回路径
6. **File 下载不回二进制也不 302**，而是 JSON `{url, expires_at}` 预签名，必须两步走；
   Managed 上传体上限 ~5MB 而 Forward 是 **200MiB**（差 40 倍）→ 大批量 JSONL 必须走 Forward
7. **`{version}` 路径参数只收数字时间戳，传 `latest` 直接 400** —— 而 Agent 绑定处的
   `skills[].version` **恰恰接受 `latest`**，语义相反，高危踩坑点
8. **Forward Thread 仍返回 `name`/`role`/`stop_reason`**，而 Managed schema 已移除这 4 个字段
9. **Effective Config 编译顺序**：企业默认 → Template → Identity Config（字段级覆盖），
   响应不含 DSL 字段，并给三个 SHA256 hash 用于免全量对比检测变更
10. **`templates/clone` 不复制 Identity Config**（三级配置的第三层不跟随）

### 新增 / 修正的矛盾

- 新增 `[disputed]`：SSE heartbeat 形态（注释行 vs 具名事件+15s）、两个 stream 端点对坏游标
  判定不一致（404 vs 400）、Forward 上传能否收二进制（字段说明拒收但同页示例传 PDF）
- **修正旧推断**：`POST /work/poll` 实为 **GET**；`update-metadata` 实为 `POST /work/{work_id}`
  （文件名不是 URL 路径段）
- **一个重要的“沉默”**：14 页权威 SSE API 参考**完全未提** 08-24 不回放历史的变更
  —— 不构成矛盾，但也无法反证，已在页内如实注明

### 过程中发现的自身错误

我给 subagent 的任务书里把 Managed 线程流路径写成了
`/sessions/{sid}/threads/{tid}/events/stream`；subagent 回查 raw 发现实际是
`/threads/{thread_id}/stream`，**拒绝按我的错误前提落笔**并在报告中指出。
这正是任务书该写“去核 raw”而不是“按我说的写”的原因。

### 最终状态（均已独立验证）

- **raw 430 页，与上游一致**：sync 重跑 0 新增 / 0 变更 / 0 orphan（幂等）
- **raw → wiki 覆盖率 430/430 = 100%**
- **lint 9 维全零**（199 个内容页）
- MANIFEST 430 条，与 raw 存活页数一致

## [2026-08-15] lint | 覆盖率审计：raw → wiki 全覆盖收口 ✅

- 触发：对上一条全量重建做完成审计——不看“做了多少”，只验“**存活的 raw 页是否都真的进了 wiki**”
- 发现：349 个存活 raw 页中有 **51 个未被任何 wiki 页引用**（50 个 Cloud Agents API 参考页 + `ip-addresses.md`）

### 根因不是单一的，分三类

| 类型 | 数量 | 说明 |
|------|------|------|
| 来源行缩写导致不可机器追溯 | 大多数 | 写成 `raw/a/b/{x,y,z}.md` 或 `raw/a/b.md + c.md + d.md`，人看得懂、grep 追不到 |
| 字段级内容真的缺失 | 24+17 | create/list 类页的请求体、查询参数、错误码未核对 |
| 我自己排任务时漏派 | 2 | `forward/vaults/create.md` 与 `list.md` 两份并行任务书都没涵盖 |

### 处理

2 个并行任务（**文件白名单互斥**，同一命名空间内也能安全并行）：
- subagent → 核心资源 29 页（agents/sessions/environments/files/memory-stores/models/skills/vaults/dreams/deployments/conventions），改 13 个文件
- `qodercli -p --dangerously-skip-permissions` → Forward Mode 20 页，改 4 个文件
- 两边实际只动了各自白名单内的 17 个文件，无越界

缩写来源行的修正**没用 LLM**，而是写了确定性脚本：把 `+ c.md` 逐级上溯解析成
磁盘上真存在的完整路径，共展开 13 个文件。

### 实质收获（不只是补引用）

1. **修正一个硬错**：Skill 绑定上限从“无硬性限制/建议≤10”改为 **硬上限 20，超限 400**（依据 `agents/create.md`）
2. **`packages` 3 种 vs 6 种矛盾解除**：请求侧仅 `apt`/`npm`/`pip` 可安装，`cargo`/`gem`/`go` 是**响应侧保留字段**——“6 种”是把响应形状误当能力清单
3. **`memory_store_ids` 确认废弃**：`sessions/create.md` 明列为不支持的旧字段，`[disputed]` 收敛为确定结论
4. **SAT 问题定性变了**：`conventions/authentication.md` 全文只讲 PAT，无 SAT 任何字样，但 4 处请求头写着 `Bearer <PAT 或 SAT>` → 这是**官方文档自身的悬空引用**，不是本库推断不足
5. **`enabled_tools` 遗留问题结论**：存在两个同名不同物——`tools[].enabled_tools`（已文档化）与 `managed_tool_config.enabled_tools`（叙事页有、API schema 缺）
6. **一个易踩坑**：Work 列表 ID **升序**（FIFO），其余资源列表一律降序
7. **`usage.credits` → `usage.total_credits`** 字段名纠正（Forward Session）

### 把教训固定下来

`scripts/lint-wiki.py` 从 7 维扩到 **9 维**，新增两道门禁让这类缺陷不能再静默发生：
- **P1 raw 未编译**：存活 raw 页未被任何 wiki 引用 → 判定“ingest 是不是真做完了”的硬指标
- **P2 来源行缩写**：`a.md + b.md` 式写法直接报错

### 最终状态

- **raw → wiki 覆盖率 349/349 = 100%**
- **lint 9 维全零：P0=0 P1=0 P2=0**（199 个内容页）
- sync 幂等：349 页 0 新增 0 变更 0 orphan

## [2026-08-15] ingest | 官网文档站重构后全量重建 ✅

- 触发：用户要求「更新知识库到最新」（距上次同步 2026-07-21 已 25 天）
- **规模：raw 88 → 363 页（+275）；wiki 90 → 199 页（+109）；命名空间 5 → 11**

### 同步层：sync-docs.sh 重写（v2）

旧脚本已完全失效：只覆盖 2/5 产品、硬编码文档清单、仍在抓取已下线的 outcomes.md。重写后：

1. **双轨源发现**：官网 `llms.txt`（459 页）+ **链接闭包**（从已抓内容的 `](/path)` 与 MDX `href="/path"` 递归发现）
   - 关键发现：**llms.txt 不可靠** —— QoderWork 整个产品的 29 页全部缺失，CLI SDK 的 `cloud-agent` 页也缺失；闭包共找回 13 页
2. **抓源码而非 HTML**：URL 加 `.md` 后缀直出 Markdown（847KB → 4KB）
3. **剥离模板噪声**：文档平台每页注入 Documentation Index 横幅，不剥会导致每页误判为“已变更”
4. 新增 `raw/MANIFEST.tsv`（349 条：local_path/source_url/sha256/fetched_at）+ `.sync-report.md` 差异报告
5. 幂等已验证：无上游变更时重跑报 0 新增 / 0 变更 / 336 无变化

修掉的 4 个自引 bug：xargs 制表符拆分失败（导致 322 页全部抓取失败）、MANIFEST 排序把表头排进数据行（误删真实条目、产生幻影 orphan）、macOS 大小写不敏感导致 `cli/Skills` 与 `cli/skills` 碰名、ERE 中 `\|` 被当字面管道。

### 结构变更（官网侧）

| 变更 | 影响 |
|------|------|
| `zh/qodercli/*` → `zh/cli/*` | 旧 URL 全 404；17 → 68 页（+ SDK 24 页）|
| `zh/qoderdesktop/*` → `desktop/*` + `user-guide/*` | 旧 URL 全 404；8 → 52 页 |
| QoderWork 从 llms.txt 除名 | URL 仍存活，靠闭包找回 33 页 |
| QoderWake | 8 → 14 页，群组任务降级、新增 WakerFlow |

### 新增 6 个命名空间

| 命名空间 | 页数 | 内容 |
|----------|------|------|
| `product-series` | 7 | 产品家族定位 + 22 篇客户案例蒸馏成方法论 |
| `release-notes` | 7 | 6 产品 changelog + 跨产品演进总览 |
| `account` | 11 | 团队/企业版、计费模型、RBAC、OpenAPI |
| `qoderplugin` | 6 | JetBrains 插件（`@database` 是其唯一对 Desktop 的正向能力差）|
| `mobile` | 3 | App/Web 远程控制与云端任务 |
| `qodercli/sdk` | 11 | CLI SDK 嵌入式集成（含 Cloud Agent runtime）|

### 执行方式

11 个并行 Ingest 任务，按命名空间隔离写入（避免写冲突）：
- 8 个 subagent：cloud-agents / qodercli 核心 / qodercli SDK ×2 / qoderdesktop / qoderwake+qoderwork / qoderplugin+mobile / qoderwork ×2
- 3 个 `qodercli -p --dangerously-skip-permissions` 后台进程：release-notes / account / product-series
- `index.md` / `log.md` / `inbox.md` / `SCHEMA.md` 由主 Agent 统一收口

坑：`nohup ... &` 启动的 qodercli 会因 tty 读写被 SIGTTIN/SIGTTOU 挂起（状态 `T`），必须加 `< /dev/null`。

### 重要变更发现

1. **⚠️ SSE 初始连接行为（2026-08-24 生效，破坏性）**：不带 `Last-Event-ID` 建连不再回放历史事件。“先发消息再建连补收”的写法会永久丢事件
2. **⚠️ Webhook 双重变更**：事件目录收窄为 14 个具名事件（通配符与 `session.created` 等下线）；HMAC 签名说明整节被删但 `signing_secret` 仍在 → 已标 `[disputed]`
3. **`WORK_DIR` 由 `/app` 改为 `/data`**：File 默认 `mount_path` 不在 `/data` 内 → Agent“找不到文件”高频根因
4. **`task` → `Agent` 更名**（Desktop Hook matcher）：旧 `"matcher": "task"` 可能失配
5. **Skill 大小矛盾解除**：上次遗留的 5MB vs 10MB 已统一为 50MB
6. **Desktop Hooks 5 → 12 事件**，新增 `http` handler 与异步唤醒（`asyncRewake`）
7. **CLI 新增**：Agent Teams / `/loop` / 沙箱 6 种后端 / 知识库+Repo Wiki / Qoder Action / `/kanban`
8. **QoderWork 三个工作台**（设计/幻灯片/写作）为其最硬的差异化能力，QoderWake 无对应物

### 证据等级维护

拿新官文校验 13 个早期逆向分析页，按“能力存在性 vs 实现细节”拆分升降（而非整块升降）：
- 官方证实的能力存在性 → `[official-docs]`；官方未提的表名/字段名 → 保持 `[reverse-engineering]`
- 共产生 **~15 处 `[disputed]`**（均并列两种说法，未覆盖旧结论）
- 修正旧错误：Waker 端口非固定 19820（被占自动顺延）、Webhook 事件 ID 前缀 `whe_` 而非 `whevt_`

### orphan 处理

13 个源页已 404 的 raw 文件**归档而非删除** → `raw/_archive/`（附 README 记录下线原因与内容去向），10 个 wiki 页的引用路径同步重写，provenance 未断。理由：页面下线 ≠ 知识失效（如 QoderWork awareness 页下线但能力仍在，只是文档改指 memory）。

### 新增工具

- `scripts/gen-index.py` — 从页面 H1 + `>` 描述重生成 index.md（彻底消除索引与内容漂移）
- `scripts/lint-wiki.py` — 7 维健康检查（P0 断链/重名、P1 格式/索引、P2 孤立/引用不足）

### Lint 结果

**P0=0 P1=0 P2=0**（199 个内容页）：0 断链 / 0 跨命名空间重名 / 0 格式缺段 / 0 未入索引 / 0 失效引用 / 0 孤立页 / 0 出站引用不足。

修复的语义错串（lint 查不出、靠人工发现）：QoderWake 与 QoderWork 曾同时存在 `qw-quickstart.md`，前者已改名 `waker-quickstart`；`index.md` 与 `ps-what-is-qoder.md` 中指错对象的引用已修正。

### 遗留待澄清（需实测或官方确认）

1. Webhook HMAC 签名是否仍生效（文档删了但 secret 字段还在）
2. `config.networking` / `allowed_hosts` 是能力下线还是文档下线
3. `memory_store_ids` 口径冲突：SDK 文档仍列为参数，但 Cloud Agents 侧标为已废弃、改走 `resources`
4. Canvas 系统与 Tracker 工具集在官方 68 页 CLI 文档中零命中 → 已标 `[disputed]`，待实测确认是否已下线
5. QoderWork 单位 Credits 消耗率官方未公开（`account/credits.md` 的参考表仅适用 Desktop，不可套用）
6. `qoderwork/user-stories/case-1` 暗示存在 case-2+，下轮可探测

## [2026-07-21] verify | Cloud Agents API 实测校验 ✅

- 触发：用户提供 PAT，对 ingest 结果做 [verified-by-api] 实测（只读调用，无副作用）
- 确认吻合：分页信封、错误信封（404=not_found_error）、Bearer 认证、Agent/Session/Skill/Memory Store/File 对象结构、Session 嵌入 agent.model 的 effective_context_window
- 新子系统端点全部存在（200）：/models /deployments /dreams /webhook_endpoints /forward/{templates,identities,batches,channels}；/forward/schedules 需 identity_id（400，与“按 Identity 列出”一致）
- 修正 2 处：
  1. environment.md：packages 实测支持 6 种（apt/pip/npm/cargo/gem/go），原仅 3 种
  2. model.md：补全实测 15 个模型目录（auto/ultimate/performance/efficient/lite/cmodel/qmodel*/kmodel*/gm51model/dmodel/dfmodel/mmodel）
- 升级证据等级 [verified-by-api]：api-conventions / model / environment

## [2026-07-21] ingest | Cloud Agents 大规模改版全量重导入 ✅

- 触发：用户报告官网 Cloud Agents 有大量更新（https://docs.qoder.com/zh/cloud-agents）
- 发现范围：14 个现有叙事页全部被重写并 2-3 倍扩充；outcomes.md 已下线（404）；新增 5 叙事页（dreams/github-repositories/ip-addresses/webhooks/best-practices-cloud-use）；新增子系统 Dreams、Deployment（定时调度）、Forward Mode（企业/模板/身份三级交付层）、Webhooks、Self-hosted Environments、Models API；新增约 150 页正式 API 参考区
- raw 策略：curated-mirror + distill（依据 Karpathy LLM Wiki「raw=精选集合」+ llms.txt 标准「llms-full.txt 已是全量兜底」+ RAG 信噪比）→ 同步 19 叙事页 + 28 精选 API 页（schema/overview/新实体定义），跳过重复 CRUD 动词页；删除 raw/cloud-agents/outcomes.md
- 完成：wiki/cloud-agents 从 20 页 → 33 页（15 实体 + 11 概念 + 5 指南 + 2 对比）
  - 新建 12 页：dream/model/webhook/forward-channel/forward-schedule/forward-batch（实体）+ tools/forward-mode/self-hosted-environment/api-conventions（概念）+ github-integration/cloud-use（指南）
  - 重编译 20 页：8 核心实体 + 7 概念 + 3 指南 + 2 对比；deployment 由“部署链路”重构为“定时调度 API 实体”；outcome-rubric 反映 outcomes.md 下线（概念并入 events/sessions）
  - 关键修正：memory_store_ids→resources 已官方化；Session 状态机新增 rescheduling/canceling；SSE 增量帧 event_start/event_delta；分页新增 page/next_page
- 更新 index.md（Cloud Agents 区）+ SCHEMA.md（cloud-agents 目录树）
- 证据等级：[official-docs] 2026-07-21
- Lint 自检：cloud-agents 内部 wikilink 0 断链；新建 12 页均有内容页入站引用（3～23 个）
- 遗留待澄清：Skill zip 大小 5MB(schema) vs 10MB(叙事) 矛盾，已在 skill.md 标注

## [2026-06-30] lint | 逆向分析内容准确性验证 ✅

- 触发：用户要求对 waker-memory.md 和 waker-permission.md 进行实际产物比对验证
- 方法：直接检查 ~/.qoderwake/ 本地文件、SQLite schema、日志、二进制字符串
- 发现偏差并修正：
  1. **存储架构描述误导**：agent.sqlite 实际是 RAG 索引库，非记忆存储 → 修正为多层存储架构说明
  2. **Tool Guard 规则数**：28条 → 29条（实际计数 dangerous_shell_commands.json）
  3. **feature-config 开关**：5个 key 本地不存在 → 标注为 [inferred]，加注警告
  4. **AgentProfileSummarizer**：精确化为 per-agent cron 任务名
  5. **index.md 中的全角括号编辑错误**：修复
- 已验证正确的内容：MCP 端点 URL ✓、Header 名 ✓、Hook 链路及 timeout ✓、CLI memory 子命令 ✓、Cron 时间 ✓

## [2026-06-30] ingest | 安装产物逆向分析——知识库深度扩展 ✅

- 触发：用户要求“做大做强”知识库，参考 ATA 文章《从 AI 编程助手到 AI 数字员工平台》的逆向分析方法
- 来源：本地安装产物逆向工程（~/.qoderwake/ + ~/.qoder/）
- 方法：4 个并行 subagent 深度扫描（SQLite schema / 安全规则 / 配置文件 / 二进制分析）
- 创建页面：13 个新 wiki 页
  - wiki/qoderwake/concepts/waker-tool-guard.md（28条安全规则引擎）
  - wiki/qoderwake/concepts/waker-hook-lifecycle.md（8阶段 Hook 链）
  - wiki/qoderwake/concepts/waker-data-model.md（70张表数据模型）
  - wiki/qoderwake/concepts/qmind-knowledge.md（QMind 知识引擎）
  - wiki/qoderwake/concepts/waker-trigger-plugins.md（3个触发器插件）
  - wiki/qoderwake/concepts/waker-identity-system.md（身份卡系统）
  - wiki/qoderwake/concepts/waker-plugin-system.md（双层插件）
  - wiki/qoderwake/concepts/waker-observability.md（日志与可观测性）
  - wiki/qoderwake/entities/waker-daemon.md（Daemon 守护进程）
  - wiki/qodercli/concepts/cli-cron-system.md（内置 Cron 调度）
  - wiki/qodercli/concepts/cli-goal-system.md（Goal 自主执行）
  - wiki/qodercli/concepts/cli-task-tracker.md（任务追踪器）
  - wiki/qodercli/concepts/cli-canvas-system.md（Canvas/Recipes）
- 自进化机制：launchd 定时任务（每天 09:30）+ kb-evolve.sh（同步/Ingest/Lint/每周一深度进化）
- index.md：已更新（+6 个新条目）
- 证据等级：[reverse-engineering] + [verified-by-api]

## [2026-06-28] ingest | QoderCLI 斜杠命令实测验证 ✅

- 触发：用户要求对比 Claude Code 命令与 Qoder CLI 命令支持情况
- Claude Code 官方文档列出 70+ 命令，Qoder 文档仅列 16 个
- 实测方法：`echo "/<cmd>" | qodercli --permission-mode bypass_permissions 2>&1`
- 实测结果：27 个 TUI 命令 + 8 个 Skill 命令已激活 + 12 个框架支持待安装 = 47 个（覆盖率 ~94%）
- 仅 3 个未识别：/workflows、/clear、/effort
- 创建 raw：raw/qodercli/commands.md（142 行）
- 更新 wiki：wiki/qodercli/concepts/cli-command-system.md（重写）
- 证据等级：[verified-by-api] + [cross-reference]

## [2026-06-28] ingest | Qoder Desktop + QoderWork 全量导入 ✅

- 来源：docs.qoder.com/zh 主站 + docs.qoder.com/zh/qoderwork
- Qoder Desktop：6 个 raw 文件（overview, quick-start, editor, agent-mode, quest, knowledge-engine, rules）
- QoderWork：7 个 raw 文件（introduction, quick-start, computer-use, skills, awareness, connectors, scheduled-tasks, im-channels）
- 创建 wiki 页面：
  - qoderdesktop：4 实体页 + 1 概念页 + 1 指南页 = 6 页
  - qoderwork：3 实体页 + 4 概念页 + 1 指南页 + 1 对比页 = 9 页
- 交叉引用：已建立（平均每页 4 个出站引用，含跨产品引用）
- SCHEMA.md：已添加 qoderdesktop + qoderwork 命名空间
- index.md：已更新 Qoder Desktop + QoderWork 部分

## [2026-06-28] ingest | Qoder Desktop Hooks 导入 ✅

- 来源：https://docs.qoder.com/zh/extensions/hooks
- 创建 raw：raw/qoderdesktop/hooks.md（197 行）
- 创建 wiki：wiki/qoderdesktop/concepts/desktop-hook-system.md（113 行）
- 关键发现：文档声称 5 事件 + 1 Handler，但明确标注“IDE/JB插件与 CLI 共享配置文件”，与 CLI 实测 30+5 矛盾
- 独有价值：工具名双向映射表（Qoder 原生名 ↔ Claude Code 兼容名）
- 证据等级：[official-docs] + [cross-reference] CLI 实测

## [2026-06-28] ingest | QoderCLI Hooks 实测修正 ✅

- 触发：用户质疑官网文档准确性，通过 qodercli 1.0.16 本地实测验证
- 发现：官网文档仅列出 4 种事件类型，实测确认支持全部 30 种事件 + 5 种 Handler 类型（与 Claude Code 完全同构）
- 验证方法：`qodercli --setting-sources "" --settings '{30个事件}' -p "say ok"` → 0 error
- 更新 raw：raw/qodercli/hooks.md（重写，从 83 行扩展到 178+ 行）
- 更新 wiki：wiki/qodercli/concepts/cli-hook-system.md（重写，从 81 行扩展到 156+ 行）
- 证据等级：[verified-by-api] + [cross-reference] Claude Code 官方文档

## [2026-06-28] ingest | QoderCLI 全量导入 ✅

- 来源：docs.qoder.com/zh/cli 全部 16 个页面（quick-start, using-cli, command, model, memory, mcp-servers, tools, skills, hooks, permissions, subagent, plugins, workflows, cloud-mode, acp, remote-control）
- 创建页面：5 实体页 + 6 概念页 + 2 指南页 + 1 对比页 = 14 页
- 实体页：cli-session, cli-model, cli-skill, cli-subagent, cli-plugin
- 概念页：cli-permission-model, cli-memory-system, cli-hook-system, cli-tool-mcp, cli-workflow-engine, cli-command-system
- 指南页：cli-quickstart, cli-cloud-remote
- 对比页：cli-vs-cloud-agents
- 交叉引用：已建立（平均每页 4-6 个出站引用，含跨产品引用）
- index.md：已更新 QoderCLI 部分
- SCHEMA.md：已添加 qodercli 产品命名空间

## [2026-06-28] ingest | QoderWake 全量导入 ✅

- 来源：raw/qoderwake/ 全部 8 个文件（overview, installation, create-waker, conversation-tasks, automated-tasks, group-tasks, examples, manage-wakers）
- 创建页面：4 个实体页 + 4 个概念页 + 2 个指南页 + 2 个对比页 = 12 页
- 实体页：waker, role, waker-group, connector
- 概念页：task-types, automated-trigger, waker-permission, waker-memory
- 指南页：qw-quickstart, waker-config-guide
- 对比页：task-types-comparison, cloud-agents-vs-qoderwake
- 交叉引用：已建立（平均每页 4-5 个出站引用，含跨产品引用）
- index.md：已更新 QoderWake 部分

## [2026-06-28] migrate | 多产品架构迁移

- 操作：raw/*.md → raw/cloud-agents/，wiki/{entities,concepts,guides,comparisons} → wiki/cloud-agents/
- 更新：SCHEMA.md 升级为多产品，index.md 改为多产品分区格式
- 影响页面：全部 20 页的来源路径更新

## [2026-06-28] lint + fix | 健康检查与修复

- 触发：手动执行 lint
- 初始分数：81/100（B 级）
- 修复 P0：memory-vs-files.md 矛盾（memory_store_ids 废弃信息不一致）
- 修复 P1：创建 outcome-rubric.md（raw/outcomes.md 缺少对应 wiki 页）
- 修复 P1：modification-checklist 孤立页——deployment + quickstart 添加入站引用
- 修复 P1：全部 20 页来源段落补全 evidence level 标注 [official-docs]
- 修复 P2：session.md 添加 [[managed-agents-threading]] + [[outcome-rubric]] 引用
- 修复 P2：event.md 添加 [[outcome-rubric]] 引用
- 更新 index.md：新增 [[outcome-rubric]] 条目
- 修复后预估分数：93/100（A 级）

## [2026-06-21] ingest | 初始全量导入

- 来源：raw/ 全部 15 个文件（overview, quickstart, define-agent, environments, sessions, tools, events-stream, skills, memory-stores, managed-agents, permission-policies, files, outcomes, vaults, container-reference）
- 创建页面：9 个实体页 + 6 个概念页 + 3 个指南页 + 2 个对比页 = 20 页
- 实体页：agent, environment, session, event, skill, memory-store, vault, deployment, file
- 概念页：occ-versioning, session-lifecycle, sse-event-stream, permission-model, managed-agents-threading, container-sandbox
- 指南页：quickstart, troubleshooting, production-checklist
- 对比页：tools-vs-skills, memory-vs-files
- 交叉引用：已建立（平均每页 4-6 个出站引用）
- index.md：已创建
