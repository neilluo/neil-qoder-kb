# Qoder Cloud Agents Wiki 维护规则 (Schema)

> 本文件定义了 wiki/ 目录的结构规范、维护操作和质量标准。
> 每次 ingest 或 lint 时，qodercli 必须严格遵循本文件的规则。

## 三层架构

```
raw/     → 不可变的原始文档镜像（sync-docs.sh 维护，LLM 只读不写）
wiki/    → LLM 生成并维护的结构化知识（本文件定义的规则）
SCHEMA.md → 你正在阅读的这份规则文件
```

## Wiki 目录结构

```
wiki/
├── index.md              # 全量页面索引（必须在每次 ingest 后更新）
├── log.md                # 操作时间线（append-only）
├── entities/             # 实体页：一个实体一个文件
│   ├── agent.md
│   ├── environment.md
│   ├── session.md
│   ├── event.md
│   ├── skill.md
│   ├── memory-store.md
│   ├── vault.md
│   ├── deployment.md
│   └── file.md
├── concepts/             # 概念页：跨实体的通用机制
│   ├── occ-versioning.md          # 乐观并发控制
│   ├── session-lifecycle.md       # Session 状态机
│   ├── sse-event-stream.md        # SSE 协议与事件类型
│   ├── permission-model.md        # 权限策略模型
│   ├── managed-agents-threading.md # 多 Agent 线程模型
│   └── container-sandbox.md       # 容器沙箱与资源限制
├── guides/               # 操作指南：面向任务的 how-to
│   ├── quickstart.md
│   ├── troubleshooting.md
│   └── production-checklist.md
└── comparisons/          # 对比分析
    ├── tools-vs-skills.md
    └── memory-vs-files.md
```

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

每个页面的"来源"段落必须标注证据等级：
- `[official-docs]` — 来自 docs.qoder.com 官方文档
- `[verified-by-api]` — 通过实际 API 调用验证
- `[user-reported]` — 来自用户反馈/社区报告（需标注日期）

## 交叉引用规则

- 使用 `[[page-name]]` 格式引用其他 wiki 页面
- page-name 为文件名（不含 .md 和目录前缀）
- 例：`[[session]]` 引用 `entities/session.md`
- 每个页面的「交叉引用」段落列出所有出站链接
- 每次更新页面时检查：是否有新的交叉引用需要添加

## 操作：Ingest

触发条件：sync-docs.sh 检测到 raw/ 文件有变化后自动触发。

流程：
0. **写入优先（不可违反）**：在 wiki/inbox.md 登记来源（pending）+ 在 wiki/log.md 追加"⏳ 进行中"。只有这两步完成后才开始处理。
1. 读取变化的 raw 文件（通过 git diff 或 SHA 对比识别）
2. 理解变化内容的语义
3. 更新 wiki/ 中受影响的页面：
   - 实体页：字段变化、新增 API、行为变化
   - 概念页：机制说明的修正或补充
   - 指南页：步骤变化、新增注意事项
4. 添加或更新交叉引用
5. 如果新内容引入了新概念/新实体，创建新页面
6. 更新 index.md
7. 在 log.md 追加条目

# 操作：Query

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

触发条件：定期维护或手动触发。

检查项：
- [ ] 矛盾：页面之间是否有冲突说明
- [ ] 过时：raw/ 已更新但 wiki 未同步的内容
- [ ] 孤立页：没有任何入站 [[引用]] 的页面
- [ ] 缺页：内容中提到但尚未创建的概念
- [ ] 交叉引用完整性：所有 [[link]] 指向存在的页面

## index.md 格式

```markdown
# Wiki 索引

## 实体
- [[agent]] — Agent 配置模板（模型、提示词、工具集）
- [[session]] — 执行任务的有状态工作会话
...

## 概念
- [[occ-versioning]] — 乐观并发控制机制
...

## 指南
- [[quickstart]] — 5 步快速开始
...

## 对比
- [[tools-vs-skills]] — 工具与技能的区别
...
```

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

## 质量标准

1. **不重复 raw** — wiki 页面是综合和提炼，不是 raw 的复制粘贴
2. **可独立阅读** — 每个页面自成一体，无需跳转就能理解核心概念
3. **交叉引用丰富** — 平均每页至少 3 个出站引用
4. **面向回答** — 内容组织方式应该让 Agent 能快速定位并回答用户问题
5. **标注来源** — 每个页面标注基于哪些 raw 文件编译，便于追踪
