# CLI Plan Mode — Plan 状态与工作方式选择

> Plan 是一个只读的"先出方案再动手"工作状态（不是权限模式），可与任意权限模式共存；本页同时给出交互 / Plan / Goal / 定时 / Loop / Workflow / Headless 七种工作方式的选型决策表。

## 概述

Plan 让 Qoder 在改代码之前先只读地探索、分析并输出一份方案，你确认后再退出 Plan 开始执行。

**关键概念纠正**：Plan 是一个独立的**工作状态**，不是权限策略。它可以和任意权限模式共存。启动参数 `--permission-mode plan` 只是为兼容旧用法保留，实际会被映射为「**默认权限模式 + 进入 Plan 状态**」。把 Plan 理解成权限模式会导致对权限行为的错误预期，见 [[cli-permission-model]]。

## 详细内容

### 七种工作方式选型

| 需求 | 用什么 | 入口 |
| --- | --- | --- |
| 边聊边做、随时干预 | **交互模式**（默认） | `qoder` |
| 改动前先看清方案 | **Plan** | `/plan` |
| 有明确完成条件，希望一直做到完成 | **Goal** | `/goal set <目标>` |
| 指定时间运行或按日历重复 | **定时任务** | cron 表达式 |
| 按固定间隔反复运行同一件事 | **`/loop`** | `/loop <间隔> <提示>` |
| 多 Agent 分工、复杂编排 | **Workflow** | `/workflows` |
| 嵌入脚本或 CI/CD | **Headless** | `qoder --print` |

对应详细页面：[[cli-goal-system]]、[[cli-cron-system]]、[[cli-loop-system]]、[[cli-workflow-engine]]、[[cli-scripting]]、[[cli-agent-team]]。

### 进入与退出 Plan

`/plan` 是**切换式**命令：执行一次进入，再执行一次退出。

```shell
/plan                          # 交互中切换
qoder --permission-mode plan   # 启动时进入（兼容写法）
```

### 确认机制：唯一无法被权限模式跳过的确认

**当 Qoder 自己请求进入或退出 Plan 时，一定会先请你确认——在任何权限模式下都如此，包括 `bypass_permissions`（YOLO）与 `auto`。**

这是权限体系里一个重要的例外：批准方案是"这次会话怎么进行"的决定，不属于权限模式能代为权衡的风险。退出 Plan 时弹出的那个对话框，就是方案被接受的那一刻。

你自己手动用 `/plan` 切换**不需要**确认。

想在 YOLO / Auto 会话里彻底关掉这个打断：

```json
{
  "general": {
    "plan": {
      "enabled": false
    }
  }
}
```

**关闭需重启生效**；关闭期间 `/plan` 与 `--permission-mode plan` 都会被拒绝。

### Plan 状态下的行为

- 读取文件、搜索代码、分析现状
- **写入受限**，产出集中在一份可评审的方案上
- 可以对方案提意见让 Qoder 迭代，直到符合预期

Plan 状态与内置的只读 `Plan` Subagent 是两件事：前者约束整个会话，后者是可被派活的子代理。见 [[cli-subagent]]。

### Plan + Goal 组合

官方推荐的组合路径：**先在 Plan 中确认方案 → 退出 Plan → `/goal set` 让 Qoder 持续自主执行到完成。**

跨进程恢复目标时，如果 Goal 执行前 Plan 处于激活状态，Qoder 会**一并恢复 Plan 状态**。这对应 Goal 状态字段里的 `planWasActive`，见 [[cli-goal-system]]。

### 何时该用 / 不该用

**该用**：

- 跨多个文件、涉及公共接口或核心逻辑的改动
- 存在多种实现方案，需要先比较再决定
- 你想在动手前先看清 Qoder 打算怎么做

**不该用**：简单明确的小改动。直接在交互模式动手更快，进 Plan 是纯开销。

### 组合使用建议

- Plan 确认方向 → Goal 自主执行到完成
- Headless + 明确权限模式 = 无人值守但受控，见 [[cli-scripting]]
- 定时任务 / Loop 触发一段固定的自动化流程

## 交叉引用

- [[cli-permission-model]] — Plan 与权限模式的关系，以及 Plan 确认无法被跳过的例外
- [[cli-goal-system]] — Plan 的下游搭档，`planWasActive` 字段的来源
- [[cli-loop-system]] — 按固定间隔重复执行
- [[cli-cron-system]] — 按日历时间触发
- [[cli-workflow-engine]] — 多 Agent 编排
- [[cli-scripting]] — Headless 模式与权限预配置
- [[cli-agent-team]] — 需要双向协作时的多 Agent 方案
- [[cli-subagent]] — 只读 `Plan` Subagent 与 Plan 状态的区别
- [[cli-quickstart]] — 交互模式入门
- [[cli-command-system]] — `/plan` 属条件性命令，需功能开关

## 来源

- raw/qodercli/plan-mode.md [official-docs] 2026-08-15
- raw/qodercli/working-modes.md [official-docs] 2026-08-15
- raw/qodercli/goal-reference.md [official-docs] 2026-08-15
- raw/qodercli/permissions.md [official-docs] 2026-08-15
