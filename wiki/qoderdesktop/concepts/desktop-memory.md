# Memory 与知识卡片

> Memory 是自动积累的长期记忆（个人偏好 + 项目特定，按成熟度/分类/项目管理）；知识卡片是从代码库编译出的结构化项目知识（架构文档 / 代码规约 / 技术栈），两者共同构成知识引擎的"长期层"。

## 概述

上下文有窗口上限，但项目知识和个人习惯需要跨会话存活。Desktop 用两套机制承接：**Memory** 记"关于人和项目的事实"（自动整理、可搜可编辑），**知识卡片** 记"关于代码库的结构化结论"（随 commit 持续追踪）。二者都是自动生成 + 允许人工干预，且都消耗 Credits。

## 详细内容

### Memory（长期记忆）

**自动积累**：随着交互进行，Desktop 逐步构建覆盖**个人开发者 / 特定项目 / 遇到过的问题**三类信息的记忆库，并**随时间自动整理与更新**。

**主动记忆**：在智能会话面板切到智能体模式，直接说"记住 XXX"即可写入；之后在会话中提问即可检索。

**查看与管理**：底部栏或左侧导航的 **知识中心** → **Memory** 面板。也可在 **Qoder IDE 设置 → 记忆** 中查看。

| 操作 | 能力 |
|------|------|
| 搜索 | 全文搜索记忆 |
| 筛选 | 按 **成熟度** / **分类** / **项目** 三个维度过滤 |
| 管理 | 编辑或移除条目 |

**记忆范围**：在项目中工作时，**全局记忆（个人偏好）与项目特定记忆同时激活**，在所有交互中生效。这意味着一条写错的全局记忆会污染所有项目 —— 定期用成熟度筛选清理。

### 知识卡片（Knowledge Cards）

从代码库编译出的三类结构化知识：

| 卡片类型 | 内容 |
|---------|------|
| **架构文档** | 模块划分、依赖关系、关键流程 |
| **代码规约（Spec）** | 项目内实际遵循的编码约定 |
| **技术栈** | 语言、框架、构建与依赖体系 |

**生成与追踪**：与 Repo Wiki **同步生成**，并在**每次 commit 时持续追踪**更新 —— 不是一次性快照。

**人工干预**：`/knowledge` 命令可介入生成与修订。

**多语言**：产物按 `zh/`、`en/` 等子目录组织。

### 团队共享的两条路径（易踩坑）

| 路径 | 条件 |
|------|------|
| **知识中心开关** | 需在 **Web 控制台**开启"知识中心"，且**仅 Teams 版可用** |
| **Git 同步** | 未开知识中心时，把 `.qoder/repowiki` 提交进 Git 共享 |

也就是说：个人版/Pro 版想让团队共用知识卡片，只有 Git 这条路。

### 成本

知识卡片与 Repo Wiki 的生成**消耗 Credits**，大仓库首次编译成本明显。计费口径见 [[acct-credit]] 与 [[acct-billing-model]]。

### 三层知识的分工（别混用）

| 层 | 存什么 | 何时用 |
|----|--------|-------|
| **代码索引** | 语义检索用的向量/符号索引 | 找代码在哪 |
| **Repo Wiki / 知识卡片** | 架构、规约、技术栈的结论 | 理解项目怎么运作 |
| **Memory** | 个人偏好 + 项目事实 + 踩过的坑 | 跨会话不重复解释 |

三者的容量与成本权衡见 [[desktop-context-engineering]]。

### 与其它能力的关系

- **Rules vs Memory**：Rules 是你**显式写下的强约束**（每次都注入，见 [[desktop-rules]]）；Memory 是**系统自动积累的软知识**。要求必须遵守的写 Rules，不要指望 Memory。
- Better Harness 的"经验沉淀"维度会统计 Memories 数量并评估是否形成闭环，见 [[desktop-better-harness]]。

### Desktop 与 CLI 的差异边界

| 维度 | Desktop | CLI（见 [[cli-memory-system]]） |
|------|---------|------|
| 查看管理 | 知识中心 Memory 面板 + 设置页，支持成熟度/分类/项目筛选 | 命令行读写 |
| 知识卡片 | 随 Repo Wiki 自动生成、commit 持续追踪 | 无同等的图形化卡片体系 |
| 团队共享 | 知识中心开关（Teams 版）或 `.qoder/repowiki` 入 Git | 走文件同步 |

底层存储与 `.qoder/` 目录约定是共通的，因此 `.qoder/repowiki` 对两侧都可见。[inferred]

## 交叉引用

- [[desktop-knowledge-engine]] — 知识引擎全貌与三类知识来源
- [[desktop-context-engineering]] — 索引 / Repo Wiki / Memory 的分工与成本
- [[desktop-rules]] — 显式强约束与自动记忆的边界
- [[desktop-better-harness]] — "经验沉淀"维度对 Memory 的评估
- [[cli-memory-system]] — CLI 侧记忆系统
- [[acct-credit]] — 知识生成的 Credits 消耗
- [[acct-billing-model]] — Teams 版与知识中心开关的版本依赖

## 来源

- raw/qoderdesktop/user-guide/knowledge-engine/memory.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/knowledge-engine/knowledge-cards.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/knowledge-engine/overview.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/repo-wiki.md [official-docs] 2026-08-15
