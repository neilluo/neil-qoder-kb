# Task Types（任务类型）

> QoderWake 的三种任务驱动模式——对话任务、自动任务和 WakerFlow，覆盖从即时交互到脚本化编排的全部场景。

## 概述

QoderWake 支持三种任务驱动方式，分别对应不同的使用场景和确定性要求。选择合适的任务类型是高效使用数字员工的关键。

> ⚠️ **2026-08 变更**：第三种类型由「群组任务」替换为 **WakerFlow**。多 Waker 群组协作降级为**对话任务内的一种模式**（见 [[waker-group]]），不再是并列的顶层任务类型。 [official-docs]

## 详细内容

### 对话任务（Chat）

最直接的派活方式——直接聊就行。入口是主导航 Chat 页面，需先选择**执行者（Waker 或群组）和工作目录**。

**交互能力**：
- 追问、调方向（随时插话）；`Enter` 发送、`Shift+Enter` 换行
- 附文件/截图（任何一轮都能贴）
- 打断（方向跑偏可以让他停）
- 审批操作（动文件/跑命令/上网时征求同意）
- 回答员工提问（选择卡片）
- 切换 AI 模型（对话中途可换）
- 看思考过程（实时推理思路）
- 看产物（代码补丁、新生成文件）—— **需打开实际文件验收**
- 群组协作（2–8 个 Waker，Leader 汇总）

**任务描述六要素**（官方推荐模板）：目标、范围、输入、约束、产出、完成标准。详见 [[waker-best-practices]]。

### 自动任务

让员工自己跑起来，适合周期性或事件驱动的场景。

**配置项**：
- 任务名和描述（建议"对象 + 动作 + 频率"命名）
- AI 模型选择
- 工作空间（本地目录/仓库/项目工作区）
- 触发方式（定时 / 事件 / API，可混用）
- 最大次数/截止日期（可选）

**管理操作**：暂停/启用、**立即运行**（隔离触发问题）、查看运行历史、事件活动页。

触发机制、`{{field}}` 占位符与失败排查见 [[automated-trigger]]。

### WakerFlow（工作流）

脚本化的多阶段编排，适合**需要确定性、可重复执行**的流程。

**核心特征**：
- 先出草稿再通过对话生成脚本；**脚本是唯一事实来源**
- 5 类节点：Phase / Worker / Parallel-Pipeline / Ask User / Action
- `meta.inputSchema` → `args` → `return` 的参数契约
- 参数覆盖链：**触发方式 > 自动运行默认参数 > 脚本默认值**
- 执行记录可查当前 Phase、Worker Result、业务日志和原始事件

完整说明见 [[waker-flow]]。

### 三者的分工边界

| 需求 | 选择 |
|------|------|
| 边聊边改、需要人在环中判断 | 对话任务 |
| 无人值守、按时间或外部事件触发 | 自动任务 |
| 多步骤、需要可重复且结果可校验 | WakerFlow |
| 跨角色协商讨论 | 对话任务中的群组模式 |

选型细节见 [[task-types-comparison]]。三类任务的状态都汇总在 [[waker-task-board]]。

## 交叉引用

- [[waker]] — 任务的执行主体
- [[automated-trigger]] — 自动任务的触发机制详解
- [[waker-flow]] — WakerFlow 的编排能力与信息来源辨析
- [[waker-group]] — 群组协作（现为对话任务子模式）
- [[waker-task-board]] — 三类任务的统一状态视图
- [[task-types-comparison]] — 三种任务类型的选型对比
- [[waker-best-practices]] — 任务描述模板与上线检查

## 来源

- raw/qoderwake/overview.md（三种任务方式） [official-docs] 2026-08-15
- raw/qoderwake/conversation-tasks.md [official-docs] 2026-08-15
- raw/qoderwake/automated-tasks.md [official-docs] 2026-08-15
- raw/qoderwake/wakerflow.md [official-docs] 2026-08-15
- raw/_archive/qoderwake/group-tasks.md（**源页已下线**，群组任务原为并列顶层类型） [official-docs] 2026-06-28
