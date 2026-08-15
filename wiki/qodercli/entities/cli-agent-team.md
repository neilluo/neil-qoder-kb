# CLI Agent Team — 多 Agent 团队协作

> Beta 能力：在一个 Qoder CLI 会话内组建多个可互发消息、共享任务清单的 teammate Agent，用于工作天然分叉又需要互相同步的任务。

## 概述

Agent Teams 让一个会话里同时存在多个 Agent：一个 **main Agent**（你直接对话的那个）和若干 **teammate**。它们通过 `SendMessage` 互发消息，并共享同一份 **Task list**，因此可以分头推进又保持进度对齐。

这是 2026-08 文档迁移后新增的能力，此前知识库完全没有。

> **Beta，默认关闭。** 启动前需开环境变量：
> ```bash
> QODER_AGENT_TEAMS=1 qoder
> ```
> 也可以把 `QODER_AGENT_TEAMS=1` 写进用户级 `$HOME/.qoder/.env`，之后的会话自动启用（改完需重启）。

## 详细内容

### 三个组成部分

| 组成 | 作用 |
| --- | --- |
| **teammate** | 独立的 Agent 实例，有自己的上下文与工具调用 |
| **`SendMessage`** | Agent 之间投递消息的工具。收件人是 teammate 名字 |
| **shared Task list** | 全团队共享的任务清单，是进度对齐的唯一事实来源 |

`SendMessage` 与跨会话消息用的是**同一个工具**，只是收件人换成 peer 会话名，见 [[cli-parallel-execution]]。

### teammate 生命周期

状态机：`running` → `idle` → `running`。

**`idle` 不等于退出**——teammate 只是当前没有待办，收到新消息或新任务会重新变成 `running`。这一点决定了不能靠"变 idle"判断工作已完成，要看 Task list。

`TeammateIdle` Hook 事件在 teammate 即将空闲时触发，可用来自动派发下一批工作，见 [[cli-hook-system]]。

**重要限制：`resume` 后 teammate 不恢复。** 恢复一个曾有团队的会话时，只有 main Agent 的上下文回来，teammate 需要重新组建。长跑任务要把中间结论落到文件或 Task list 里，不要只留在 teammate 的上下文中。

### TUI 中的切换

Agent Teams 在**单窗口**内切换，不开新面板：

1. 按向下键进入 agents 列表
2. 回车切换到目标 Agent
3. `Esc` 返回

### 与 Subagent 的区别

| 维度 | Subagent | Agent Team teammate |
| --- | --- | --- |
| 通信方向 | 单向：主 Agent 派活 → 子代理返回总结 | 双向：任意两个成员可互发消息 |
| 生命周期 | 一次调用内存活，结束即销毁 | 会话内长期存在，`idle` 后可复活 |
| 上下文 | 独立、隔离，结果以摘要回传 | 独立，但通过共享 Task list 与消息保持对齐 |
| 适用任务 | 单个聚焦子任务（探索、只读分析） | 长期分工协作（前端 / 后端 / 测试并行） |
| 稳定性 | 正式能力 | **Beta**，需环境变量开关 |

判断标准：**只需要一个结果摘要用 Subagent；需要来回协商与进度同步用 Agent Team。** 见 [[cli-subagent]]。

需要多阶段、并发分支、验证轮次的**可复用编排**，应该用动态工作流而不是 Agent Team，见 [[cli-workflow-engine]]。

### 实践建议

- **从 2~4 个成员起步**。成员越多，消息与上下文开销增长越快。
- 按**可独立验证的边界**切分成员（按模块、按层），而不是按流程步骤切分——按步骤切分会导致成员之间串行等待，退化成一条低效流水线。
- 任何要跨 `resume` 存活的结论都写进文件或 Task list。
- 团队规模上去后注意 Credits 消耗，用 `/usage` 与 `/insights` 观测，见 [[cli-insights-usage]]。

## 交叉引用

- [[cli-subagent]] — 单向派活的轻量替代方案，与 Agent Team 的选型对照
- [[cli-parallel-execution]] — `SendMessage` 的另一个用途：跨会话消息；以及 worktree 隔离
- [[cli-workflow-engine]] — 需要可复用多阶段编排时的正确选择
- [[cli-hook-system]] — `TeammateIdle` 事件可用于自动派发工作
- [[cli-task-tracker]] — shared Task list 的底层任务模型
- [[cli-insights-usage]] — 多 Agent 场景下的 Credits 观测
- [[cli-reference-index]] — `QODER_AGENT_TEAMS` 等环境变量速查

## 来源

- raw/qodercli/agent-teams.md [official-docs] 2026-08-15
- raw/qodercli/hooks-reference.md [official-docs] 2026-08-15
- raw/qodercli/settings-reference.md [official-docs] 2026-08-15
