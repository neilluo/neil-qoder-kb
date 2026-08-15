# CLI Goal 自主执行系统

> 为会话设定一个持久化目标，Agent 自动切到 `auto` 权限模式并**锁定 Shift+Tab** 持续执行；目标带**所有权（`ownerSessionId`）**，其他会话必须 `/goal take` 才能更新，进程意外终止时 `Active` 会**降级为 `Paused`**。

## 概述

Goal 适合有**清晰终点**的任务——「把测试全部修绿」「重构直到构建通过」「实现某功能并自测通过」。设定后 CLI 把目标拆解成步骤持续执行，尽量减少中途打扰，直到达成或被主动停止。

Goal 不是权限模式，而是**自主执行状态**，它通过副作用改变权限模式。这个区分和 Plan 一样，见 [[cli-plan-mode]]。

三条最容易踩的：**`--turns` 非正整数会被静默忽略**、**权限模式还原有条件（仅当当前仍是 `auto`）**、**新窗口不会静默继承别的会话的目标**。

## 详细内容

### 子命令全表

| 命令 | 参数 | 作用 |
| --- | --- | --- |
| `/goal set` | `<描述> [--turns <N>]` | 创建或更新目标；**自动切到 `auto` 权限模式** |
| `/goal status` | 无 | 显示描述、状态、已用轮数、已用时间 |
| `/goal pause` | 无 | 暂停目标，**恢复设定前的权限模式** |
| `/goal resume` | 无 | 恢复被暂停的目标，重新进入 `auto` |
| `/goal take` | 无 | 认领由其他会话拥有的目标 |
| `/goal clear` | 无 | 移除目标并恢复设定前的权限模式 |

**直接运行 `/goal`（不带子命令）等同于 `/goal status`。**

```shell
/goal set 修复所有失败的单元测试，直到 npm test 全部通过
/goal set 重构支付模块并保证测试通过 --turns 30
```

`<描述>` 必填，省略会提示用法。`--turns <N>` 必须是**正整数**，非法值**被忽略**（不报错、不中断）——所以 `--turns 0` 或 `--turns abc` 的结果是「无轮数上限」，而不是「立即停止」。

### 状态机（官方三态）

| 状态 | 含义 | 进入方式 |
| --- | --- | --- |
| `Active` | 进行中 | `/goal set`、`/goal resume` |
| `Paused` | 已暂停 | `/goal pause`；**进程意外终止后下次启动自动降级** |
| `TurnLimited` | 达到轮数上限 | `turnsUsed` 达到 `maxTurns` |

目标**完成时自动清除**——之后 `/goal status` 会提示当前没有活跃目标。也就是说官方三态里**没有独立的「完成」态**，完成即消失。

### 状态字段（持久化）

| 字段 | 说明 |
| --- | --- |
| `objective` | 目标描述 |
| `status` | `Active` / `Paused` / `TurnLimited` |
| `maxTurns` | 最大轮数上限（可选） |
| `turnsUsed` | 已用轮数 |
| `timeUsedSeconds` | 已用时间（秒） |
| `ownerSessionId` | **拥有该目标的会话 ID**，用于多会话协作 |
| `planWasActive` | 目标激活前是否处于 Plan 模式，用于恢复后还原 |

### 官方文档 vs 二进制实测的差异 [disputed]

本页早期内容来自 QoderCLI 1.0.16 的二进制逆向分析。官网 2026 年发布 `goal.md` / `goal-reference.md` 后，两边并非完全一致，**两组结论都保留**：

| 维度 | 官方文档 `goal-reference.md` [official-docs] | 二进制实测 1.0.16 [reverse-engineering] | 判断 |
| --- | --- | --- | --- |
| 状态取值 | `Active` / `Paused` / `TurnLimited`（**首字母大写，3 态**） | `active` / `complete` / `blocked` / `paused`（**小写，4 态**） | **[disputed]**。官方无 `complete`（完成即清除）与 `blocked`；实测无 `TurnLimited` |
| 状态文件位置 | 未公开路径，仅称「持久化保存」 | `~/.qoder/goals/current-goal.json` | 实测路径未被官方证伪，视为**实现细节** |
| 所有权字段 | `ownerSessionId` | 未记录 | 官方新增能力，实测版本可能尚无此字段 |
| Plan 还原字段 | `planWasActive` | 未记录 | 同上 |
| 内部工具名 | 未公开 | `CreateGoal` / `GetGoal` / `UpdateGoal` + `GoalManager` | 官方从不暴露工具名，**不构成矛盾** |
| Completion Audit | 未提及；只说「Qoder 判断目标已达成时自动标记完成并清除」 | 独立审计机制，防虚假完成 | **[disputed]**：官方措辞未确认存在独立审计环节 |

结论倾向：**`blocked` 与 `complete` 很可能是内部状态枚举**（`UpdateGoal` 的入参取值），而 `Active` / `Paused` / `TurnLimited` 是**面向用户展示的状态**。二者可以并存于同一实现，因此把它标为 [disputed] 而非删除任一侧。

### 权限模式的自动切换与还原

| 触发 | 权限行为 |
| --- | --- |
| `/goal set` | 切到 `auto`，**锁定 Shift+Tab**；记录切换前的模式 |
| `/goal resume` | 重新进入 `auto` |
| `/goal pause` | 恢复设定前的模式 |
| `/goal clear` | 恢复设定前的模式 |

> **还原是有条件的：只有当前仍为 `auto` 时才还原之前的模式。**

这条约束的实际含义：如果目标激活期间你通过其他途径把模式改成了别的值，`/goal clear` 不会把它抢回去。判定细节见 [[cli-permission-model]]。

`auto` 模式下的行为：安全读取与工作区内编辑自动批准；风险动作被拒绝或交给 AI 分类器判断；**受保护路径直接拒绝**。所以 Goal 并不等于「什么都能干」。

### 跨会话持久化与所有权

三条规则：

- 目标**随会话持久化**，不因关闭窗口消失
- 进程被意外终止时若目标处于 `Active`，**下次启动自动降级为 `Paused`**，需 `/goal resume` 重新激活
- 目标记录 `ownerSessionId`；其他会话看到目标时**默认不能直接更新**，必须先 `/goal take` 认领

设计意图很明确：**避免新窗口静默继承另一个会话未完成的目标**。`/goal status` 在目标由他人持有时会给出提示。

多会话并行场景见 [[cli-parallel-execution]]。

### 与 Plan 配合

推荐组合：**先用 Plan 分析问题、确认方案，再进入 Goal 让 CLI 自主执行到完成**。

`planWasActive` 字段负责一致性：若进入 Goal 前 Plan 处于激活状态，`/goal resume`（**包括进程重启之后**）会一并恢复 Plan 状态。

### 轮数上限的语义

`--turns <N>` 限制的是**目标执行的最大对话轮数**，达到上限后 CLI 停下来等指示，状态转入 `TurnLimited`。

注意这与 Headless 的 `--max-turns`（单次查询总轮次）、Subagent 配置里的 `maxTurns`（单个子代理上限）是**三个不同层级的限额**，见 [[cli-subagent]]。

### 适用场景

| 场景 | 目标描述示例 | 预期行为 |
| --- | --- | --- |
| 大型重构 | `重构 UserService，拆分为 3 个模块` | 读代码、创建文件、迁移逻辑、更新依赖 |
| Bug 修复 | `修复支付超时问题，通过所有测试` | 分析日志、定位、修复、运行测试验证 |
| 知识库维护 | `同步官方文档并更新所有过时 wiki 页面` | 执行 sync、diff 检测、逐页更新 |

不适合 Goal 的：**没有可判定终点的任务**（如「优化一下性能」）——CLI 无法自证达成，只会耗完轮数。

### 与其他系统的协同

- **定时任务**：定时触发 Goal，见 [[cli-cron-system]]
- **任务追踪**：Goal 执行期间的子任务与后台任务在 `/tasks` 可见，见 [[cli-task-tracker]]
- **远程控制**：从手机端发起或观察 Goal，见 [[cli-cloud-remote]]
- **用量观测**：Goal 长时间自主执行的 Credit 消耗，见 [[cli-insights-usage]]

## 交叉引用

- [[cli-permission-model]] — `auto` 模式的判定与还原条件
- [[cli-plan-mode]] — Plan 工作状态与 `planWasActive` 还原
- [[cli-cron-system]] — 定时触发 Goal
- [[cli-task-tracker]] — 目标执行期间的任务可见性
- [[cli-session]] — 会话与 `ownerSessionId` 的关系
- [[cli-parallel-execution]] — 多会话下的目标所有权争用
- [[cli-cloud-remote]] — 远程发起与观察 Goal
- [[cli-insights-usage]] — 自主执行的用量与成本
- [[cli-subagent]] — 三层 `maxTurns` 的区别
- [[cli-command-system]] — `/goal` 在斜杠命令体系中的位置
- [[cli-reference-index]] — `/goal` 子命令与状态字段速查
- [[automated-trigger]] — QoderWake 的自动触发（跨产品对比）

## 来源

- raw/qodercli/goal.md [official-docs]
- raw/qodercli/goal-reference.md [official-docs]
- QoderCLI 1.0.16 二进制逆向分析（CreateGoal/GetGoal/UpdateGoal + GoalManager） [reverse-engineering] 2026-06-30
- ~/.qoder/goals/current-goal.json 结构分析 [reverse-engineering] 2026-06-30
