# Knowledge Engine（知识引擎）

> Desktop 的知识中枢：把代码库与对话过程中产生的知识自动沉淀为 Repo Wiki、知识卡片和 Memory 三类资产，让 Agent 每次对话都比上次更了解你的项目。

## 概述

知识引擎解决的是"每开一个新会话都要重新解释项目"的浪费。它有两条自动沉淀路径（代码侧、对话侧），产出三类资产，Agent 按需自动调用。直接收益是**减少重复踩坑、提升回答精度、降低 Credit 消耗**。

## 详细内容

### 三类知识资产

| 资产 | 内容 | 沉淀路径 | 详情 |
|------|------|----------|------|
| **Repo Wiki** | 基于代码库自动生成的结构化文档 | 代码侧自动生成 | 产物在 `.qoder/repowiki` |
| **知识卡片** | 高密度知识单元：架构文档 / 代码规约 / 技术栈 | 生成 Repo Wiki 时自动提炼，每次 commit 持续追踪 | 见 [[desktop-memory]] |
| **Memory** | 踩坑记录、决策依据、个人偏好与项目经验 | 对话侧交互中自动提炼 | 见 [[desktop-memory]] |

### 自动沉淀的两条路径

1. **代码侧**：生成 Repo Wiki 时，系统自动把代码意图与设计方案提炼为知识卡片；
2. **对话侧**：与 Agent 交互过程中，踩坑记录与决策依据自动提炼为 Memory。

两条路径都不需要人工整理，但都**可以人工干预**（`/knowledge` 修订卡片、Memory 面板编辑条目）。

### 入口

**知识中心**：底部栏或左侧导航进入，内含 Repo Wiki、知识卡片与 Memory 面板。另可从 **Qoder IDE 设置 → 记忆** 查看记忆条目。

### 知识引擎 vs 代码索引（常被混淆）

| | 代码索引 | 知识引擎 |
|---|---------|---------|
| 回答的问题 | "这段代码在哪" | "这个项目是怎么运作的" |
| 形式 | 语义检索索引 | 结构化文档 + 记忆条目 |
| 更新时机 | 文件变更即时 | 生成时 + 每次 commit 追踪 |
| 成本 | 索引构建成本 | **消耗 Credits** |

两者叠加使用，容量与成本权衡见 [[desktop-context-engineering]]。

### 团队共享

- 开启 Web 控制台的**「知识中心」开关**（**仅 Teams 版**）可在团队间共享；
- 否则把 `.qoder/repowiki` 提交进 Git 同步。详见 [[desktop-memory]]。

### 与 Quest / Experts 的协同

Quest 中的长程任务最受益：Agent 不必每轮重新探索项目结构，直接读知识卡片确定架构与规约。多专家并行时（见 [[desktop-experts]]）知识资产是各专家共享的项目认知基线。

### 与 Better Harness 的关系

`/better-harness` 的**「经验沉淀」维度**直接评估知识引擎资产是否形成闭环（有没有把踩过的坑变成可复用知识），见 [[desktop-better-harness]]。

### Desktop 与 CLI 的差异边界

`.qoder/repowiki` 与 Memory 存储对两侧共享，但**知识中心 UI、卡片可视化与 Repo Wiki 生成入口是 Desktop 独有**。CLI 侧的记忆机制见 [[cli-memory-system]]。[inferred]

## 交叉引用

- [[desktop-memory]] — Memory 与知识卡片的字段、管理与共享细节
- [[desktop-context-engineering]] — 索引 / Repo Wiki / Memory 的三层分工与成本
- [[desktop-rules]] — 显式规则，与自动沉淀互补
- [[desktop-quest]] — 知识中心在 Quest 拓展功能中的入口
- [[desktop-editor]] — Editor 中 Agent 自动调用知识资产
- [[desktop-better-harness]] — 评估经验沉淀是否闭环
- [[cli-memory-system]] — CLI 侧记忆系统对照
- [[acct-credit]] — 知识生成的 Credits 消耗

## 来源

- raw/qoderdesktop/user-guide/knowledge-engine/overview.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/knowledge-engine/knowledge-cards.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/knowledge-engine/memory.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/repo-wiki.md [official-docs] 2026-08-15
