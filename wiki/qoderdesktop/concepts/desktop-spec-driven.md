# Spec 驱动与目标驱动开发

> Quest 提供两种长程任务的组织范式：Spec 驱动（先写规格、人工审核、再执行）与目标驱动（给目标、Agent 自主多回合迭代，默认上限 10 回合）；二者可叠加使用。

## 概述

复杂任务失败往往不是"模型不会写代码"，而是"没说清要做什么"和"没人在中途纠偏"。Spec 驱动把需求先固化成可审核的文档再执行，解决前者；目标驱动让 Agent 自己判断是否达标并反复迭代，解决后者。Spec 卡片上可以直接打开"目标"开关，把一份已审核的规格交给 Goal 引擎自主推进。

## 详细内容

### Spec 驱动的五步流程

| 步骤 | 做什么 | 关键交互 |
|------|--------|---------|
| 1. 需求澄清 | Agent 就模糊点反问 | 三个动作：**Recommend**（让它给建议）/ **Continue**（继续追问）/ **Skip**（跳过澄清直接生成） |
| 2. 生成 Spec | 产出结构化规格 | 四要素：**需求描述 / 设计方案 / 任务拆分 / 验收标准** |
| 3. 审核 Spec | 人工把关 | 两种改法：**对话式修改**（说哪里不对）+ **行内批注**（在文档上标） |
| 4. 执行监控 | 按任务拆分逐项实现 | 可暂停 / 介入 / Steer |
| 5. 审查提交 | Diff 审查后提交 | 见 [[desktop-scheduled-tasks]] |

**验收标准（步骤 2 的第四要素）是最容易被跳过也最值钱的一段** —— 它是后续 Goal 判定"是否达标"和 Hooks `Stop` 门禁的判据来源。

### Spec 卡片的两个扩展开关

- **设置定时**：把这份 Spec 变成周期性执行的任务（如每晚跑一次依赖升级），见 [[desktop-scheduled-tasks]]。
- **目标开关**：把 Spec 交给目标驱动引擎，转为多回合自主迭代执行。

### 目标驱动（Goal-Driven）

**开启方式**：会话中输入 `/goal`，或用输入框旁的 **+** 按钮打开目标开关。

**回合上限**：默认**最多 10 回合**。可在 *设置 → 集成 → 内置能力 → 目标驱动执行* 中调整。回合耗尽即停 —— 长任务被"莫名中断"时先看这个值，而不是怀疑模型。

**编辑目标的生效时机**：

| 任务状态 | 修改目标后 |
|---------|-----------|
| 运行中 | **下一回合**生效 |
| 已暂停 | **立即**生效 |

### Goal 与 Spec 的取舍

| 维度 | Spec 驱动 | 目标驱动 |
|------|----------|---------|
| 起点 | 一份人工审核过的规格 | 一句可验证的目标 |
| 人工介入点 | **执行前**（审核 Spec） | **执行中**（观察回合、随时改目标） |
| 适合 | 需求复杂、改动面大、多人协作要留痕 | 目标明确但路径未知（修 flaky 测试、把覆盖率提到 80%、消除某类告警） |
| 风险 | Spec 写歪则整轮白做 | 回合耗尽仍未达标；判据模糊会反复绕 |

两者不互斥：**先 Spec 定清"做什么与怎么验收"，再开目标开关让它自己迭代到验收标准通过**，是长程任务成功率最高的组合。[inferred]

### 与其它能力的配合

- 执行落在哪个环境（本地 / Worktree / SSH / WSL / Dev Container）见 [[desktop-execution-env]]。
- 多专家并行推进同一 Spec 见 [[desktop-experts]]。
- 用 Hooks `Stop` 事件把"验收标准"变成确定性门禁（不过就不许结束）见 [[desktop-hook-system]]。
- 目标判据里的项目约定来自 [[desktop-rules]] 与 [[desktop-knowledge-engine]]。

### Desktop 与 CLI 的差异边界

| 维度 | Desktop | CLI |
|------|---------|-----|
| Spec 产物 | 可视化卡片 + 行内批注审核 | 无对应的图形审核界面 |
| 目标驱动 | `/goal` + 设置项调回合上限 | 见 [[cli-goal-system]] |
| 任务编排 | Quest 流水线（暂停/Fork/Steer） | 见 [[cli-workflow-engine]] |

`/goal` 这个入口两侧同名，但 Desktop 侧的回合上限有 GUI 设置项、且目标状态与 Quest 任务卡片绑定。

## 交叉引用

- [[desktop-quest]] — Spec / Goal 的宿主视图与任务生命周期
- [[desktop-scheduled-tasks]] — Spec 卡片设置定时、任务管理与审查提交
- [[desktop-execution-env]] — 执行落地环境与隔离选择
- [[desktop-experts]] — 多专家并行执行同一份规格
- [[desktop-hook-system]] — 用 `Stop` 事件把验收标准变成硬门禁
- [[cli-goal-system]] — CLI 侧目标驱动实现
- [[cli-workflow-engine]] — CLI 侧的任务编排对照
- [[desktop-chat-modes]] — Quest 两种模式与 Spec / Goal 的可用性

## 来源

- raw/qoderdesktop/user-guide/quest/spec-driven.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/goal-driven.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/overview.md [official-docs] 2026-08-15
