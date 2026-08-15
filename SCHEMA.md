# Qoder Products Wiki 维护规则 (Schema)

> 本文件定义了 wiki/ 目录的结构规范、维护操作和质量标准。
> 每次 ingest 或 lint 时，Agent 必须严格遵循本文件的规则。
> 覆盖 Qoder 全系列产品（见下方命名空间表）。

## 三层架构

```
raw/{ns}/          → 不可变的原始文档镜像（sync-docs.sh 维护，LLM 只读不写）
raw/MANIFEST.tsv   → 同步清单：local_path / source_url / sha256 / fetched_at
raw/_archive/      → 源页已 404 但 wiki 仍引用的历史快照（归档而非删除）
wiki/{ns}/         → LLM 生成并维护的结构化知识（本文件定义的规则）
SCHEMA.md          → 你正在阅读的这份规则文件
```

## 产品命名空间规则

每个产品/领域占据独立命名空间：`raw/{ns}/` + `wiki/{ns}/`，
内部统一使用 `entities/` `concepts/` `guides/` `comparisons/` 四分类。

| 命名空间 | 说明 | 文件名前缀 |
|----------|------|------------|
| `cloud-agents` | 云端托管 Agent 沙箱 API | （无前缀，历史原因）/ 新页用 `ca-` |
| `qodercli` | 终端 AI Coding Agent | `cli-` |
| `qodercli/sdk` | CLI SDK（嵌入式集成接口） | `sdk-` |
| `qoderdesktop` | 桌面 Agentic IDE（Editor + Quest） | `desktop-` |
| `qoderplugin` | JetBrains 系 IDE 插件 | `jb-` |
| `qoderwork` | 桌面端智能工作助手（非编程场景） | `qw-` |
| `qoderwake` | 本机部署数字员工团队 | `waker-` |
| `mobile` | 移动 App 与 Web 端（远程控制 / 云端任务） | `mob-` |
| `account` | 账号 / 团队版 / 企业版 / 计费 | `acct-` |
| `release-notes` | 跨产品版本发布历史（扁平结构） | `rn-` |
| `product-series` | 产品家族总览 + 客户实践蒸馏 | `ps-` |

仅存在于 raw 层、不单独建 wiki 命名空间的源：
- `raw/customer-cases/` —— 22 篇客户案例，蒸馏到 `wiki/product-series/`

### 文件名全局唯一（硬约束）

`[[wikilink]]` 是**全局扁平命名空间**（只认文件名，不认目录），因此：
1. 跳产品的页面文件名绝不得重名，必须带上表中分配的前缀
2. 新建页前先确认同名页不存在（`python3 scripts/lint-wiki.py` 会把重名报为 P0）
3. 历史教训：QoderWake 与 QoderWork 曾同时存在 `qw-quickstart.md`，
   导致跨产品引用错串——后改为 `waker-quickstart` / `qw-quickstart` 区分

## Wiki 目录结构

```
wiki/
├── index.md              # 全量导航（由 scripts/gen-index.py 自动生成，勿手改）
├── log.md                # 操作时间线（append-only）
├── inbox.md              # 来源状态机
└── {ns}/                 # 每个命名空间（见上表）
    ├── entities/         # 实体页：有独立生命周期的对象（Agent / Session / Waker / Team…）
    ├── concepts/         # 概念页：机制与原理（权限模型 / 事件流 / 计费模型…）
    ├── guides/           # 指南页：可操作的 How-to（快速开始 / 排障 / 最佳实践）
    └── comparisons/      # 对比页：选型与差异矩阵
```

例外：`release-notes/` 使用扁平结构（每产品一页 changelog + 一页跨产品总览），
不分四类目录——因为版本历史既不是实体也不是概念。

**页面清单不在本文件维护**（曾经手写枚举，页数过百后必然过时）。
当前存在哪些页，以 `wiki/index.md` 为唯一事实源；它由脚本从实际文件生成。

## 页面格式规范

每个 wiki 页面必须包含：

```markdown
# 页面标题

> 一句话描述（什么+为什么重要）

## 概述
[2-3 句核心说明]

## 详细内容
[主体内容，使用表格、代码块、列表]

## 交叉引用
- [[相关页面1]] — 关联说明
- [[相关页面2]] — 关联说明

## 来源
- raw/xxx.md（标注基于哪些 raw 文件编译）
```

## 证据等级标注

每个页面的“来源”段落必须标注证据等级：
- `[official-docs]` — 来自 docs.qoder.com 官方文档
- `[verified-by-api]` — 通过实际 API 调用验证
- `[user-reported]` — 来自用户反馈/社区报告（需标注日期）
- `[reverse-engineering]` — 通过安装产物逆向分析（配置文件/DB schema/二进制分析）
- `[inferred]` — LLM 推理得出、无直接来源支撑（不得冒充上述四类）
- `[disputed]` — 多个来源矛盾，**并存两种说法**，不直接覆盖旧结论

### 证据等级升降规则

当官方文档后来覆盖了早期逆向结论时，**不要整块升降**，而是拆分判定：
- 能力的**存在性**被官方证实 → 升为 `[official-docs]`
- 具体**实现细节**（表名/字段名/内部模块名）官方未提 → 保持 `[reverse-engineering]`
- 官方与逆向**相互矛盾** → `[disputed]` 并列，注明两边依据

逆向分析页（如 [[waker-tool-guard]] [[desktop-security-audit]] [[waker-data-model]]）
即使官网无对应文档也**不得删除** —— 它们是本知识库相对官文的增量价值。

## 交叉引用规则

- 使用 `[[page-name]]` 格式引用其他 wiki 页面
- page-name 为文件名（不含 .md 和目录前缀）
- 例：`[[session]]` 引用 `entities/session.md`
- 每个页面的「交叉引用」段落列出所有出站链接
- 每次更新页面时检查：是否有新的交叉引用需要添加

## 操作：Ingest

触发条件：`scripts/sync-docs.sh` 检测到 raw/ 有新增或变更后触发。

流程：
0. **写入优先（不可违反）**：在 wiki/inbox.md 登记来源（pending）+ 在 wiki/log.md
   追加“⏳ 进行中”。只有这两步完成后才开始处理。
1. 读 `.sync-report.md`（sync 生成的差异报告：新增 / 变更 / orphan 三类清单）
2. 对**变更**文件用 `git diff <file>` 精读实际差异（切勿通读全文，浪费上下文）；
   对**新增**文件读全文
3. 更新 wiki/ 中受影响的页面：
   - 实体页：字段变化、新增 API、行为变化、限制值变化
   - 概念页：机制说明的修正或补充
   - 指南页：步骤变化、新增注意事项
4. 多篇 raw → 一篇主题页（**多对一映射**），不要给每个 raw 页 1:1 建 wiki 页
5. 添加或更新交叉引用；新概念/新实体则创建新页（遵守前缀规则）
6. 处理 orphan（源页已 404）：移入 `raw/_archive/` 并把 wiki 引用路径改为
   `raw/_archive/...`，**不要直接删除** —— 页面下线 ≠ 知识失效
7. 跑 `python3 scripts/gen-index.py` 重生成 index.md
8. 跑 `python3 scripts/lint-wiki.py`，修到 P0=0
9. inbox 改 done，log.md 关闭 ⏳ 条目

### 并行 Ingest 约束

大规模 ingest 建议按命名空间拆成多个并行任务（subagent 或 `qodercli -p`），但：
1. 每个任务**只得写自己的 `wiki/{ns}/`**，靠目录隔离避免写冲突
2. `index.md` / `log.md` / `inbox.md` / `SCHEMA.md` **统一由主 Agent 收口**，
   并行任务一律禁写（否则互相覆盖）
3. 任务结束后需回报：新建页 / 更新页 / 重要变更 / 遗留待澄清

## 操作：Query

触发条件：用户向 subagent 提问。

流程：
1. 读取 wiki/index.md 定位相关页面
2. 读取相关 wiki 页面获取编译后的知识
3. 如果 wiki 中信息不足，回退到 raw/ 文件补充
4. 如果 raw/ 中也没有，使用 WebFetch 访问官网
5. 回答完成后，执行「回写判定」（见下文）

## 操作：Query 回写（Compounding）

每次 Query 回答完成后，**必须**检查以下触发条件。满足任一条即执行回写：

### 触发条件（满足任一即回写）

1. **跨页综合** — 回答综合了 3+ 个 wiki/raw 页面的内容 → 创建新的 comparison 或 concept 页
2. **纠错补充** — 回答修正了 wiki 中的错误或补充了缺失内容 → 更新对应页面
3. **新话题** — 回答涉及了 wiki 中不存在的概念/实体/操作 → 创建新页面
4. **深度解析** — 回答产生了超越 raw 文档表层的深入分析（如排障经验、最佳实践组合） → 创建 guide 页

### 回写执行步骤

1. 将回答内容按 SCHEMA 页面格式规范重新组织
2. 放入对应类型目录（entities/concepts/guides/comparisons）
3. 添加 `## 来源` 段落，注明 `来自用户查询 [YYYY-MM-DD]`
4. 添加/更新交叉引用 [[wikilink]]
5. **必须**更新 wiki/index.md
6. **必须**在 wiki/log.md 追加条目：`## [YYYY-MM-DD] query-writeback | 页面标题`

### 不回写的情况

- 纯 raw 内容的直接转述（没有综合价值）
- 一问一答式的简单查询（如"API 地址是什么"）
- 回答内容已经存在于 wiki 中（避免重复）

## 操作：Lint

触发条件：每次 ingest 后必跑；或定期维护 / 手动触发。

```bash
python3 scripts/lint-wiki.py          # P0/P1/P2 分级报告
python3 scripts/lint-wiki.py --json   # 机器可读
```

脚本自动检查 9 维（P0 必须为 0 才能收工）：

| 级别 | 检查项 | 说明 |
|------|--------|------|
| P0 | 断链 | `[[wikilink]]` 指向不存在的页面 |
| P0 | 跨命名空间重名 | 文件名冲突会导致引用错串 |
| P1 | 页面格式 | 缺 H1 / 概述 / 交叉引用 / 来源 段落 |
| P1 | 索引缺失 | 页面存在但未登记进 index.md |
| P1 | 索引失效 | index.md 引用了不存在的页面 |
| P1 | **raw 未编译** | 存活的 raw 页没被任何 wiki 页引用——要么没 ingest，要么 provenance 丢了 |
| P2 | **来源行缩写** | 写成 `a.md + b.md + c.md` 只有首个是完整路径，其余 grep 追不到 |
| P2 | 孤立页 | 无任何入站 `[[引用]]` |
| P2 | 引用不足 | 出站 `[[wikilink]]` < 3 |

关于最后两项（它们是一次真实教训）：2026-08-15 那轮 ingest 后做覆盖率审计，发现 51 个
raw 页无人引用。其中大部分并非内容缺失，而是来源行被写成了
`raw/a/b/{x,y,z}.md` 或 `raw/a/b.md + c.md + d.md` 这类缩写 —— **人看得懂，机器追不到**。
所以来源行一律一行一个完整路径，不准缩写。

脚本盖不到、需人工/LLM 判定的两维：
- **矛盾**：同一事实在不同页面给出不一致说法（应标 `[disputed]` 并存）
- **语义错串**：链接能解析但指错了对象（如两产品各有同名概念页）

## index.md 格式

**index.md 是自动生成的，不要手改**（手改会在下次生成时被覆盖）。

```bash
python3 scripts/gen-index.py            # 写入 wiki/index.md
python3 scripts/gen-index.py --stdout   # 只预览
```

生成规则：
- 标题取页面的 H1，描述取 H1 之后的第一行 `> 一句话描述`
- 因此：**想改索引里的描述，去改页面自己的那行 `>`**，两边永不漂移
- 命名空间顺序与标题在 `scripts/gen-index.py` 的 `NAMESPACES` 里配置
- 顶部有一个“从哪里开始”路由表，新增跨产品入口页时在脚本里维护

新增一个命名空间时需改两处：本文件的命名空间表 + `gen-index.py` 的 `NAMESPACES`。

## log.md 格式

```markdown
# 操作日志

## [2026-06-21] ingest | 初始导入
- 来源：raw/ 全部 15 个文件
- 创建页面：9 个实体页 + 6 个概念页 + 3 个指南页 + 2 个对比页
- 交叉引用：已建立

## [2026-06-22] ingest | overview.md 更新
- 变化：新增 Deployment 相关内容
- 更新页面：[[agent]], [[deployment]], index.md
```

### 脚本工具箱

| 脚本 | 用途 |
|------|------|
| `scripts/sync-docs.sh` | 同步 raw（llms.txt 发现 + 链接闭包 + SHA 差异 + 生成报告） |
| `scripts/gen-index.py` | 从页面重生成 wiki/index.md |
| `scripts/lint-wiki.py` | 7 维健康检查（P0/P1/P2） |
| `scripts/kb-evolve.sh` | 每日自进化（同步 / Ingest / Lint / 深度进化） |
| `scripts/regression.py` | 回归测试（tests/regression-cases.yaml） |
| `scripts/com.neil.kb-evolve.plist` | macOS launchd 定时任务（每天 09:30） |

### sync-docs.sh 关键设计（v2）

1. **源发现双轨**：先读官网 `llms.txt` 标准索引，再做**链接闭包**
   （从已抓内容的 `](/path)` 与 MDX `href="/path"` 递归发现）。
   —— llms.txt 并不可靠：实测 QoderWork 整个产品的 29 个页全部缺失，
   CLI SDK 的 cloud-agent 页也缺失，全靠闭包找回。
2. **抓取源码而非 HTML**：每页 URL 加 `.md` 后缀直出 Markdown（847KB → 4KB）。
3. **剥离模板噪声**：文档平台会在每页顶部注入固定的 Documentation Index 横幅，
   入库前剥掉，否则每页都会被误判为“已变更”。
4. **不做动词级 curation（两次教训后的定论）**：API 参考区全量镜像，仅跳限时活动页（`events/`）。
   历史：第一版用白名单（只留 schemas/create/list）误杀 81 个语义唯一端点；
   第二版改黑名单（跳 get/update/delete/archive），并声称“已逐页核实无唯一语义”——
   **这个声称被真实 API 证伪**：`DELETE /forward/templates/{id}` 实测 405，
   `archive` 才是该资源唯一移除路径；且 vaults/sessions/environments/memory-stores
   同时有 delete 和 archive，硬删 vs 软删的差异本身就是关键知识。
   raw 是镜像层、单页仅 ~4KB，全量拉取的成本远低于判错一页就造成静默知识空白。
   **不要再引入任何形式的动词级筛选。**
5. **大小写归一**：macOS 文件系统大小写不敏感，远端的 `cli/Skills`、`account/Billing`
   必须小写落盘，否则清单与实际文件名不一致、被误判为 orphan。
6. **幂等**：无上游变更时重跑应报 0 新增 / 0 变更（可用作健康自检）。

### 自进化机制

`kb-evolve.sh` 由 launchd 每天 09:30 拉起，依次执行同步 → Ingest → Lint；
每周一额外执行一轮**深度进化**：扫描本机安装产物（`~/.qoder*/`）的变化，
识别官文未覆盖的新知识点，产出 `[reverse-engineering]` 页面。

## 质量标准

1. **不重复 raw** — wiki 页面是综合和提炼，不是 raw 的复制粘贴
2. **可独立阅读** — 每个页面自成一体，无需跳转就能理解核心概念
3. **交叉引用丰富** — 平均每页至少 3 个出站引用
4. **面向回答** — 内容组织方式应该让 Agent 能快速定位并回答用户问题
5. **标注来源** — 每个页面标注基于哪些 raw 文件编译，**一行一个完整路径**，便于机器追溯
6. **raw 全覆盖** — 每个存活的 raw 页都应至少被一个 wiki 页引用；lint 的 P1
   「raw 未编译」维度守这条，它是判定“ingest 是不是真的做完了”的硬指标
