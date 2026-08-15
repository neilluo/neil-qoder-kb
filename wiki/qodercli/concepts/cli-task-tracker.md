# CLI 任务追踪与后台任务面板

> 三套不同的东西共用「任务」一词：官方的 **`/tasks` 后台任务面板**（别名 `/bg` `/background`）、**`/kanban` 远端看板面板**，以及**持久化任务工具集**——它在本机 1.0.16 二进制里叫 `Tracker*`，在官方 SDK 文档里叫 `TaskCreate/TaskGet/TaskUpdate/TaskList`。**这套能力没有下线，官方是有文档的，只是换了名字。**

## 概述

「任务」在 CLI 里有三个层面，混淆它们会导致找不到入口：

| 层面 | 是什么 | 入口 | 证据 |
| --- | --- | --- | --- |
| **后台任务** | 正在运行的后台 Shell 命令与后台 Subagent 的运行时状态 | `/tasks`（别名 `/bg` `/background`） | [official-docs] |
| **远端看板** | 列出**远端 kanban 后端**的条目，非本地任务 | `/kanban` | [official-docs] + [reverse-engineering] |
| **持久化任务追踪** | 任务 + 依赖关系（阻塞/被阻塞） | Agent 工具调用（无斜杠命令） | [official-docs]（存在性）+ [reverse-engineering]（1.0.16 实现细节） |

**排障时找的通常是第一个**：想知道「刚才那个后台测试跑完了吗」用 `/tasks`，不是 `/kanban`。

> **2026-08-15 本机复核结论（推翻此前的「疑似下线」）**：Tracker 工具集在本机 `qodercli-1.0.16` 二进制中**完整存在**（6 个 Tool 类 + `TrackerService` + schema），且在本机保留的 **0.2.2 / 0.2.16 / 1.0.8 / 1.0.14 / 1.0.16 全部 5 个版本中都存在**，从未被移除。此前判定「官方零命中」是因为**搜索关键词用错了**——官方把这套工具改名为 `Task*` 并写在 SDK 参考页里，grep `tracker` 自然命中不到。详见下方「命名代际对账」。

## 详细内容

### `/tasks`：后台任务面板 [official-docs]

| 项目 | 说明 |
| --- | --- |
| 别名 | `/bg`、`/background` |
| 快捷键 | **`Ctrl+T` 展开查看完整任务列表** |
| 能看什么 | 后台 Shell 命令与后台 Subagent 的**状态与输出** |
| 能做什么 | **停止仍在运行的任务** |

两类内容会出现在这里：

- **后台 Shell**——明确要求后台运行的命令，无论执行时长都会建立后台任务；完成/失败/需处理时结果自动回流主会话，见 [[cli-tool-mcp]]
- **后台 Subagent**——并行拆分的子任务，包括 `isolation: worktree` 的隔离执行，见 [[cli-subagent]]

> **干净的 Subagent worktree 在结束后自动删除，有改动的则保留。** 所以 `/tasks` 里消失的任务不代表 worktree 一定被清掉了，见 [[cli-parallel-execution]]。

### `/kanban`：远端看板面板 [official-docs] + [reverse-engineering]

官方文档只给出一句定位（「以看板视图查看任务」、「打开看板面板」），并把它与 `/tasks` 并列推荐用于**跟踪工作流进度**——`/workflows` 管编排，`/tasks` 与 `/kanban` 跟踪推进情况，见 [[cli-workflow-engine]]。

**本机二进制补上了官方未公开的数据来源**（1.0.16 设置 schema，原文：「Configuration for the built-in /kanban panel that lists items from a remote kanban backend.」）：

| 设置项 | 含义 |
| --- | --- |
| `kanban.baseUrl` | kanban 后端地址（如 `http://localhost:7001`）；`/kanban` 查询 `${baseUrl}/api/kanban` |
| `kanban.owner` | 后端上的用户名，**只显示属于该用户的条目** |
| `kanban.defaultProduct` | 未显式指定时的默认 `product` 过滤 |
| `kanban.defaultOwner` | 未显式指定时的默认 `owner` 过滤 |

这改写了对 `/kanban` 的理解：它**不是本地任务的看板视图**，而是一个**外部 kanban 系统的客户端**；卡片详情字段包括 `Description`、`Ref Type`、`Ref URL`。

> **未配置则为空**：本机 `~/.qoder/settings.json` 中没有 `kanban` 键，`baseUrl` 未设，因此 `/kanban` 在本机不会有内容。这是配置缺失，不是能力缺失。

> **与 Desktop 的 canvas kanban 同名不同物**：`~/.qoder/canvas/kanban/index.canvas.tsx` 是 **Qoder Desktop** 的 Canvas 面板，渲染本地会话（字段 `taskId`/`sessionId`/`workspace`/`sessionFile`），与 CLI `/kanban` 的远端后端语义**完全无关**。见 [[cli-canvas-system]]。

`kanban` 字符串在 `qodercli-0.2.2` 中 0 命中、在 1.0.16 中 25 命中，说明这是 0.2.2 之后**新增**的能力。

### 持久化任务工具集：`Tracker*`（本机 1.0.16）与 `Task*`（官方）

这是**同一条能力线的两个代际**。

#### 本机 1.0.16 实测：`Tracker*` [reverse-engineering]

二进制偏移 64075068 处的工具名常量表（与 `Skill`、`AskUserQuestion`、`ExitPlanMode`、`Agent`、`EnterWorktree`、`ImageGen`、`CronCreate` 等已知工具并列）：

```text
jH="TrackerCreateTask",zH="TrackerUpdateTask",xH="TrackerGetTask",
$H="TrackerListTasks",fH="TrackerAddDependency",cH="TrackerVisualize"
```

偏移 73043632 处的模块导出表进一步证实这是**真实实现**而非残留字符串：

```text
TrackerVisualizeTool, TrackerUpdateTaskTool, TrackerTaskSchema, TrackerService,
TrackerListTasksTool, TrackerGetTaskTool, TrackerCreateTaskTool, TrackerAddDependencyTool,
TRACKER_VISUALIZE_TOOL_NAME, TRACKER_UPDATE_TASK_TOOL_NAME, TRACKER_LIST_TASKS_TOOL_NAME,
TRACKER_GET_TASK_TOOL_NAME, TRACKER_CREATE_TASK_TOOL_NAME, TRACKER_ADD_DEPENDENCY_TOOL_NAME
```

| 工具 | 功能 |
| --- | --- |
| `TrackerCreateTask` | 创建任务（支持 epic / task / bug 类型） |
| `TrackerUpdateTask` | 更新任务状态/描述 |
| `TrackerGetTask` | 查询单个任务详情 |
| `TrackerListTasks` | 列出所有任务（支持按 type / parentId 过滤） |
| `TrackerAddDependency` | 添加任务间依赖关系 |
| `TrackerVisualize` | 生成 ASCII 任务图 |

schema 实测片段（确认 epic/task/bug 与依赖、父子关系）：

```text
epic","task","bug"],description:"Type of the task."},
parentId:{type:"string",description:"Optional ID of the parent task."},
dependencies:{type:"array",...
T.EPIC="epic";T.TASK="task";T.BUG="bug"
TASK_TYPE_LABELS = {epic:"[EPIC]", task:"[TASK]", bug:"[BUG]"}
状态枚举：OPEN="open"; IN_PROGRESS="in_progress"; …
```

任务类型：

| 类型 | 用途 | 典型场景 |
| --- | --- | --- |
| `epic` | 史诗级大任务 | 「重构支付模块」 |
| `task` | 具体子任务 | 「实现 PaymentService」 |
| `bug` | 缺陷修复 | 「修复超时问题」 |

依赖关系：Task B 依赖 Task A → **A 完成前 B 不应开始**；支持多对多依赖；`TrackerVisualize` 输出关系图：

```text
[epic] 重构支付模块 ─┬─ [task] 接口设计 ✅
                     ├─ [task] 实现 Service ⏳ ← depends on 接口设计
                     ├─ [task] 单元测试 ⬜ ← depends on 实现 Service
                     └─ [bug] 修复超时 ✅
```

典型协同模式（与 Goal 配合）：

```text
/goal set "重构支付模块"
  ↓
TrackerCreateTask(type=epic, "重构支付模块")
  ↓
TrackerCreateTask(type=task, "接口设计")
TrackerCreateTask(type=task, "实现 Service")
TrackerAddDependency("实现 Service" → "接口设计")
  ↓
逐个执行，完成后 TrackerUpdateTask(status=done)
  ↓
TrackerVisualize() 输出进度
```

#### 官方文档：`Task*` [official-docs]

`raw/qodercli/sdk/references-typescript.md` 的内置工具表把这套能力归为分类「**持久化任务**」：

| 官方工具名 | 说明 |
| --- | --- |
| `TaskCreate` | 创建任务 |
| `TaskGet` | 获取任务详情 |
| `TaskUpdate` | 更新任务字段、状态**和依赖** |
| `TaskList` | 列出任务 |
| `TodoWrite` | 设 `QODER_FEATURE_TASKS=false` 时**替代**持久化 Task 工具的轻量回退 |

官方 schema 确认依赖能力真实存在：`TaskGetOutput` 包含 `blocks: string[]` 与 `blockedBy: string[]`；`TaskUpdateInput` 包含 `addBlocks?` 与 `addBlockedBy?`。另外 `raw/qodercli/hooks-reference.md` 列有 `TaskCreated` 钩子（「创建任务时」）。

#### 命名代际对账 [disputed]

两代**不是纯改名**，schema 也做了简化：

| 维度 | 本机 1.0.16 `Tracker*` | 官方文档 `Task*` | 判断 |
| --- | --- | --- | --- |
| 工具数 | 6（含 `AddDependency`、`Visualize`） | 4（依赖折入 `TaskUpdate`，无 Visualize） | 官方为新代 |
| 任务类型 | `epic` / `task` / `bug` | **无 type 字段** | 新代可能取消分类 |
| 状态枚举 | `open` / `in_progress` / … | `pending` / `in_progress` / `completed` / `deleted` | 官方为准 |
| 依赖表达 | `dependencies` + `parentId` | `blocks` / `blockedBy` | 官方为准 |
| `QODER_FEATURE_TASKS` 开关 | **1.0.16 二进制中 0 命中** | 文档已列 | 官方文档对应**比 1.0.16 更新**的版本 |
| 任务持久化位置 | 本机未找到落盘文件 | 未公开 | **仍待澄清** |

因此：能力的**存在性已被官方证实**（按 SCHEMA 升降规则升为 `[official-docs]`）；`Tracker*` 这组**具体内部名称与 epic/task/bug 细节**官方未提，保持 `[reverse-engineering]`。

**实际使用建议**：写代码/调 SDK 时用官方的 `TaskCreate/TaskGet/TaskUpdate/TaskList`；`Tracker*` 名称仅用于读懂较旧版本的日志与行为。需要可靠的多步骤编排时，仍优先 Workflow 或 Subagent 编排。

### 与其他机制的关系

| 需求 | 用什么 |
| --- | --- |
| 看后台命令/子代理跑到哪了 | `/tasks`，本页 |
| 看远端 kanban 后端的条目 | `/kanban`（需先配 `kanban.baseUrl`） |
| 维护带依赖的持久化任务 | `TaskCreate` / `TaskUpdate` 等持久化 Task 工具 |
| 编排可重复的多步骤流程 | [[cli-workflow-engine]] |
| 长周期自主达成目标 | [[cli-goal-system]] |
| 并行拆分与隔离执行 | [[cli-parallel-execution]] |
| 按计划定时触发 | [[cli-cron-system]] |

## 交叉引用

- [[cli-tool-mcp]] — 后台命令与事件监控的产生方式
- [[cli-subagent]] — 后台 Subagent 与 `isolation: worktree`
- [[cli-parallel-execution]] — 并行任务与 worktree 清理规则
- [[cli-workflow-engine]] — `/workflows` 与 `/tasks` `/kanban` 的配合
- [[cli-goal-system]] — Goal 执行期间的任务可见性
- [[cli-cron-system]] — 定时触发的任务
- [[cli-session]] — `Ctrl+T` 展开任务列表
- [[cli-command-system]] — `/tasks` `/kanban` 在斜杠命令体系中的位置
- [[cli-reference-index]] — 斜杠命令与别名速查
- [[cli-canvas-system]] — Desktop 的 canvas kanban，与本页 CLI `/kanban` 同名不同物

## 来源

- raw/qodercli/slash-reference.md [official-docs] 2026-08-15
- raw/qodercli/built-ins.md [official-docs] 2026-08-15
- raw/qodercli/tools.md [official-docs] 2026-08-15
- raw/qodercli/parallel-tasks.md [official-docs] 2026-08-15
- raw/qodercli/interface.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md 内置工具表「持久化任务」分类：TaskCreate / TaskGet / TaskUpdate / TaskList [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md 持久化任务输入输出类型（TaskGetOutput 的 blocks/blockedBy、TaskUpdateInput 的 addBlocks/addBlockedBy、状态枚举 pending/in_progress/completed/deleted） [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md TodoWrite 与 QODER_FEATURE_TASKS=false 回退机制 [official-docs] 2026-08-15
- raw/qodercli/hooks-reference.md 的 TaskCreated 钩子（「创建任务时」） [official-docs] 2026-08-15
- ~/.qoder/bin/qodercli/qodercli-1.0.16 偏移 64075068 工具名常量表（TrackerCreateTask / TrackerUpdateTask / TrackerGetTask / TrackerListTasks / TrackerAddDependency / TrackerVisualize） [reverse-engineering] 2026-08-15
- ~/.qoder/bin/qodercli/qodercli-1.0.16 偏移 73043632 模块导出表（TrackerService / TrackerTaskSchema / 六个 Tool 类 / TRACKER_*_TOOL_NAME） [reverse-engineering] 2026-08-15
- ~/.qoder/bin/qodercli/qodercli-1.0.16 任务类型与标签 schema（epic/task/bug、parentId、dependencies、TASK_TYPE_LABELS、状态枚举 open/in_progress） [reverse-engineering] 2026-08-15
- ~/.qoder/bin/qodercli/ 下 0.2.2 / 0.2.16 / 1.0.8 / 1.0.14 / 1.0.16 五个版本均命中 TrackerCreateTask（证明从未移除） [reverse-engineering] 2026-08-15
- ~/.qoder/bin/qodercli/qodercli-1.0.16 对 QODER_FEATURE_TASKS 零命中（官方文档对应更新版本） [reverse-engineering] 2026-08-15
- ~/.qoder/bin/qodercli/qodercli-1.0.16 设置 schema 中的 kanban 配置块（baseUrl 查询 ${baseUrl}/api/kanban、owner、defaultProduct、defaultOwner） [reverse-engineering] 2026-08-15
- ~/.qoder/settings.json 无 kanban 键（本机 /kanban 未配置） [reverse-engineering] 2026-08-15
