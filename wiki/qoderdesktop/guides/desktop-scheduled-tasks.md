# Qoder Desktop 定时任务与任务管理

> Quest 的任务生命周期运营手册：用 `/schedule` 建定时任务、用任务看板管理并行 Quest 状态、用审查面板完成 Diff 审查与 Git 提交。

## 概述

Quest 把长程任务拆成「创建 → 调度 → 监控 → 审查 → 提交」的闭环。定时任务解决"到点自动跑"，任务管理解决"多任务并行时怎么看得住"，审查与提交解决"Agent 产出怎么落到 Git"。三者共用同一个任务对象，因此本页把它们合成一条运营链路来看。

## 详细内容

### 定时任务（Scheduled Tasks）

两种创建方式：在 Quest 对话框输入 `/schedule` 唤出任务表单；或直接用自然语言表达时间意图（如"每天早上 9 点跑一次回归"），Qoder 识别后自动弹出表单。

任务表单 5 个字段：

| 字段 | 说明 |
|------|------|
| 任务名称 | 用于在列表中识别 |
| 计划时间 | 一次性或周期性执行时间 |
| 任务指令 | 到点交给 Agent 的提示词 |
| 模型选择 | 见 [[desktop-model-system]] |
| Goal 开关 | 开启则以目标驱动方式多轮自治执行，见 [[desktop-spec-driven]] |

**查看与管理**：左边栏时钟图标进入定时任务列表；会话右侧概要板块也会显示该会话关联的定时任务。**一个会话支持挂多个定时任务**。

⚠️ **硬前提**：定时任务依赖 IDE 处于运行状态 —— 到点时 Qoder IDE 必须没退出。开启「保持系统唤醒」可阻止机器休眠导致的漏跑。Spec 卡片也可直接「设置定时」，把一份已审核的 Spec 变成周期性执行的任务。

### 任务管理（Task Management）

**创建任务**时可配置 4 项：任务指令、执行模式（Agent / Experts，创建后不可切换）、执行环境（Local / Worktree，见 [[desktop-execution-env]]）、模型。

**组织与检索**：左侧任务列表支持按工作区分组、排序、按状态筛选，以及一键重置筛选条件。

**四种任务状态**：

| 状态 | 含义 | 你要做什么 |
|------|------|-----------|
| **Running** | Agent 正在执行 | 观察即可，可 Pause |
| **Action Required** | 等待用户决策（权限确认、危险命令、澄清问题） | 必须介入，否则任务停滞 |
| **Ready** | 执行完成，产物待审查 | 进审查面板做 Diff 审查与提交 |
| **Error** | 执行异常终止 | 看报错，必要时 Fork 重试 |

**Pause / Resume**：运行中任务可暂停，暂停期间修改指令会在恢复后生效（Goal 模式下暂停中的编辑立即生效，运行中的编辑下一轮生效）。

**Fork 会话**：从任意一轮对话 Fork 出新会话，**继承该轮之前的全部上下文，之后独立演进**，适合"同一起点试不同方案"或"从出错前一轮重来"。Editor 视窗同样支持 Fork。

> 注意：编辑历史消息会触发工作区文件回滚 —— 想保留现状去试新方案时应该用 Fork，而不是编辑旧消息。

### 审查与提交（Review & Commit）

审查面板分三区：变更文件列表、Diff 视图、Git 操作区。

**三种查看范围**：

| 范围 | 含义 |
|------|------|
| Current Quest | 本 Quest 全部变更（默认视角） |
| Last Turn | 仅最近一轮的变更，适合逐轮 review |
| All Uncommitted | 工作区所有未提交变更，含 Agent 之外的改动 |

**审查动作**：
- 对代码行和 Diff 做**批注**，批注作为上下文回传给 Agent 触发修改。
- **Stage / Unstage / Discard** 文件级操作。⚠️ Stage 需要项目是 Git 仓库；**Hunk 级不支持单独 Stage / Discard**，粒度只到文件。
- 外部改动（Agent 之外的编辑）会被打上黄色 ⚠️ 标记，提醒你这不是本次 Agent 的产出。
- **Commit / Push / Create New Branch** 就在面板内完成，commit message 可自动生成。

Ultra Review 可作为提交前的深度审查补充，见 [[desktop-ultra-review]]。

### 一条典型闭环

1. `/schedule` 建"每天 20:00 跑依赖巡检"，模型选 Auto，开 Goal 开关。
2. 到点任务自动创建为 Quest，执行环境选 Worktree 以隔离主工作区。
3. 状态从 Running 变 Action Required（Agent 要执行 `npm audit fix --force`）→ 你确认或拒绝。
4. 状态变 Ready → 打开审查面板，切 Last Turn 逐轮看 Diff，对可疑改动加批注让 Agent 修。
5. Stage → 自动生成 commit message → Commit → Create New Branch → Push。

### Desktop 与 CLI 的差异边界

| 维度 | Desktop（Quest） | Qoder CLI |
|------|-----------------|-----------|
| 定时任务 | `/schedule` 图形表单 + 左边栏时钟入口；**依赖 IDE 常驻运行** | 见 [[cli-cron-system]]，以命令与配置文件方式定义 |
| 任务看板 | 四状态看板 + 工作区分组 + 平铺多窗格并行比对 | 见 [[cli-task-tracker]]，以 TODO/任务列表形式呈现 |
| 目标驱动 | Goal 开关（默认最多 10 回合，可在设置中调） | 见 [[cli-goal-system]] |
| 审查提交 | 图形 Diff + 批注 + 文件级 Stage/Discard + 面板内 Commit/Push | 依赖外部 git 命令 |
| 远程触发 | 移动端可远程控制 Quest，见 [[desktop-remote-deeplink]] | 见 [[cli-cloud-remote]] |

## 交叉引用

- [[desktop-quest]] — 任务看板、三栏布局与工作区组织的宿主视图
- [[desktop-execution-env]] — Local / Worktree 执行环境选择与工作树上限
- [[desktop-spec-driven]] — Goal 开关与 Spec 卡片"设置定时"的来源
- [[desktop-ultra-review]] — 提交前的多视角深度审查
- [[desktop-model-system]] — 定时任务表单中的模型选择与成本倍率
- [[desktop-remote-deeplink]] — 移动端远程控制与「保持电脑唤醒」的联动
- [[cli-cron-system]] — CLI 侧定时任务
- [[cli-task-tracker]] — CLI 侧任务追踪

## 来源

- raw/qoderdesktop/user-guide/quest/scheduled-tasks.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/task-management.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/review-and-commit.md [official-docs] 2026-08-15
