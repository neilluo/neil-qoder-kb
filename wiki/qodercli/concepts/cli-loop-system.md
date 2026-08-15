# CLI Loop System — 自动循环执行

> `/loop` 让一段提示或斜杠命令按固定间隔或由 Agent 自排节奏反复执行，带轮次与积分双上限、7 天自动过期，落盘到项目的定时任务文件。

## 概述

Loop 把"重复做同一件事"变成一条命令。它有**两种模式**，由你写的语法决定：

| 模式 | 触发条件 | 实现机制 |
| --- | --- | --- |
| **固定间隔** | 显式给出间隔（前导 token 或尾随 `every` 子句） | 换算成 cron，落到定时任务系统 |
| **动态节奏** | 没给间隔 | Qoder 自行决定下次运行时间，范围 `[60, 3600]` 秒 |

创建后**立即执行一次**，不等第一个间隔到达。

## 详细内容

### 语法与解析优先级

解析按以下顺序，命中即停：

1. **前导 token**——`/loop 5m 跑一次测试`
2. **尾随 `every` 子句**——`/loop 跑一次测试 every 5m`
3. 都没有 → **动态节奏**

### 间隔单位与最小粒度

单位：`s`（秒）/ `m`（分）/ `h`（时）/ `d`（天）。

**调度最小粒度是 1 分钟**。写成秒时按 `ceil(N/60)` 向上取整成分钟——`/loop 30s ...` 实际每 1 分钟跑一次，`/loop 90s ...` 实际每 2 分钟跑一次。

cron 换算：

| Loop 写法 | 等价 cron |
| --- | --- |
| `1m` | `*/1 * * * *` |
| `5m` | `*/5 * * * *` |
| `1h` | `0 * * * *` |
| `2h` | `0 */2 * * *` |
| `1d` | `0 0 * * *` |

### 标记（flags）

| 标记 | 作用 |
| --- | --- |
| `--durable` | 让任务持久化，跨会话存活 |
| `--durable <N>d` | 持久化并指定存活天数 |
| `--permanent` / `-p` | 永久任务，不受 7 天自动过期约束 |
| `--max-turns <N>` | 轮次预算上限，达到即停 |
| `--max-credits <N>` | 积分预算上限，**允许小数** |

两个上限是 Loop 相对裸定时任务最重要的增量能力——无人值守的循环最大风险是烧光额度，`--max-credits` 是唯一的硬闸。

### 落盘位置与字段

持久化的循环任务写入项目下的 `.qoder/scheduled_tasks.json`，与普通定时任务同一个文件。Loop 额外写入这些字段：

| 字段 | 说明 |
| --- | --- |
| `fireCount` | 已触发次数 |
| `creditsUsed` | 已消耗积分 |
| `maxTurns` | 轮次上限 |
| `maxCredits` | 积分上限 |

基础字段（`id`、`cron`、`prompt`、`createdAt`、`lastFiredAt`、`recurring`）与定时任务共用，见 [[cli-cron-system]]。

### 自动过期

**未标 `--permanent` 的周期任务在创建后 7 天自动过期清理。** 这是刻意的安全设计：忘记删除的循环不会无限期烧钱。需要长期运行的任务必须显式 `--permanent`，并配合 `--max-credits` 兜底。

### `/crontab` 面板

`/crontab` 打开循环与定时任务面板，比 `/tasks` 更适合管理 Loop：

- **USAGE 列**显示 `fireCount` 与 `creditsUsed`，是判断循环是否跑飞的第一眼信息
- 按 `t` 修改轮次上限
- 按 `b` 修改积分上限

> `/crontab` 出现在 `loop.md` / `loop-reference.md`，但**未收录进官方 `slash-reference.md` 清单** [disputed]，见 [[cli-command-system]]。

### 与相邻能力的选型

| 需求 | 用什么 |
| --- | --- |
| 按固定时刻触发（每天 9:00） | 定时任务 cron，见 [[cli-cron-system]] |
| 按固定间隔反复执行同一段提示 | Loop 固定间隔模式 |
| 反复尝试直到某个条件满足 | **Goal**，见 [[cli-goal-system]]——Loop 是"按时重跑"，Goal 是"达成即停" |
| 一次性大批量并行改动 | `/batch` + worktree，见 [[cli-parallel-execution]] |
| 多阶段可复用编排 | 动态工作流，见 [[cli-workflow-engine]] |

Loop 与 Goal 的核心区别：**Loop 的终止条件是时间/预算，Goal 的终止条件是目标达成。** 需要"每小时检查一次 CI，直到全绿"这类语义时，正确做法是 Loop 外层 + Goal 内层，而不是单用其中一个。

### 无人值守注意事项

- Loop 触发的运行**不弹权限窗**——权限模式决定风险动作是被自动放行还是被拒绝。无人值守时用 `auto`（风险动作交分类器判断/拒绝）而不是 `bypass_permissions`，见 [[cli-permission-model]]。
- 循环任务的调度带**抖动**（最多后延间隔的 10%，上限 15 分钟），不要依赖精确到秒的触发时刻。
- 同一项目目录由文件锁保证只有一个进程驱动调度，多开终端不会重复触发。

## 交叉引用

- [[cli-cron-system]] — Loop 固定间隔模式的底层调度器与 `.qoder/scheduled_tasks.json` 格式
- [[cli-goal-system]] — "达成即停"语义，与 Loop 的"按时重跑"互补
- [[cli-permission-model]] — 无人值守运行时权限模式的选择
- [[cli-command-system]] — `/loop`、`/crontab` 的命令归属与官方清单差异
- [[cli-task-tracker]] — `/tasks` 中查看 Loop 任务
- [[cli-insights-usage]] — 积分消耗的全局观测
- [[cli-parallel-execution]] — 一次性大批量改动的替代方案
- [[cli-reference-index]] — Loop 标记与 cron 语法速查

## 来源

- raw/qodercli/loop.md [official-docs] 2026-08-15
- raw/qodercli/loop-reference.md [official-docs] 2026-08-15
- raw/qodercli/scheduled-reference.md [official-docs] 2026-08-15
- raw/qodercli/scheduled-tasks.md [official-docs] 2026-08-15
