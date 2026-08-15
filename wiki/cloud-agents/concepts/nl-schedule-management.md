# 自然语言管理 Schedule

> 终端用户可在 Forward 会话中用自然语言创建/查询/删除 [[forward-schedule]]，前提是所用 Template 显式启用了三个 Schedule 托管工具（默认关闭）。

## 概述

这是 Schedule API 之上的一条**用户侧入口**：用户在 Web 或 IM Channel 会话里描述「做什么 + 什么时候」，Agent 代为调用 Schedule 管理工具落地成真实 Schedule 对象。落库后的对象与 API 创建的完全等价 —— 同样的 `trigger_policy`、同样在独立 Session 中运行、同样可用 Schedule Runs API 查询。区别只在入口，不在数据模型。

## 详细内容

### 前提：Template 必须启用托管工具

三个工具默认**不启用**，必须通过 Template 的顶层字段 `managed_tool_config.enabled_tools` 显式开启：

| 能力 | 托管工具 |
| --- | --- |
| 创建 Schedule | `create_forward_schedule` |
| 查询 Schedule | `list_forward_schedules` |
| 删除 Schedule | `delete_forward_schedule` |

| 场景 | 接口 |
| --- | --- |
| 创建 Template 时启用 | `POST /api/v1/forward/templates` |
| 为已有 Template 启用/调整 | `POST /api/v1/forward/templates/{template_id}` |

`managed_tool_config` 与 `name`、`model`、`environment_id` 同层：

```json
{
  "name": "Schedule assistant",
  "model": "ultimate",
  "environment_id": "env_xxx",
  "managed_tool_config": {
    "enabled_tools": [
      "create_forward_schedule",
      "list_forward_schedules",
      "delete_forward_schedule"
    ]
  }
}
```

更新时 `enabled_tools` 是**整体替换**语义，不是增量合并 —— 想保留已有工具必须重传全集。

排查手段：让 Agent 回答「你当前有哪些工具？」，确认列表中是否出现上述工具名。

### 与 Schedule API 的关系

| | 自然语言入口 | Schedule API |
| --- | --- | --- |
| 调用方 | 终端用户（会话内） | 开发者（HTTP） |
| 前置条件 | Template 启用托管工具 | 仅需 PAT/SAT 权限 |
| 触发策略 | Agent 从自然语言推断 cron/once/interval | 调用方显式指定 `trigger_policy` |
| 时区 | 未指定时默认 `Asia/Shanghai` | `timezone` 通常必填 |
| 「删除」 | 实为**归档**（历史 Run 仍可查） | `archive` 与 `delete` 语义区分明确 |
| 产物 | 同一个 `sched_` 对象 | 同一个 `sched_` 对象 |

两条路径写的是同一份数据：自然语言创建的 Schedule 可以被 `GET /forward/schedules` 列出，也可以被 API 暂停或归档。

### 用户需要说清的四件事

时间、任务、输出要求、时区。缺关键信息时 Agent 会先反问确认，尤其是监控类任务（需要频率、业务日期、年份、起止时间、触发条件）。

三类典型表述：

- **周期**：「每个工作日上午 9 点，汇总过去 24 小时的 AI 行业新闻，选出最重要的 5 条并附来源链接。」→ `cron`
- **单次**：「2 小时后检查这份报告，列出所有数据前后不一致的地方。」→ `once`（相对延迟）
- **固定间隔**：「从 2027 年 5 月 1 日 9:00 到 18:00，每 30 分钟检查一次机票价格，低于 600 元时告诉我。」→ `interval`

### 删除的实际语义

自然语言「删除」= **归档**：任务停止运行，历史 Schedule Run 仍可查询。若描述匹配到多个 Schedule，系统**不执行删除**，而是返回候选项要求用户指定具体 `sched_` ID —— 这是防误删的设计。

### 执行结果去向

| 创建场景 | 结果投递 |
| --- | --- |
| 普通 Web 会话 | 回到创建任务的原会话；执行时会话不在线也不丢，下次打开可见未展示结果 |
| IM Channel 会话 | 投递到对应 [[forward-channel]] 会话 |
| 任意场景 | `GET /forward/schedule-runs` / `/{id}` 查执行记录、状态与错误信息 |

Schedule 在**独立执行 Session** 中运行，执行过程不会污染创建它的会话上下文。

### 使用限制

- `cron` / `interval` 的触发粒度或间隔**不得小于 1 分钟**。
- `once` 的相对延迟不受该频率下限约束，但延迟时长必须 > 0。
- **Schedule 运行期间不能再创建、查询或删除其他 Schedule** —— 防止定时任务自我复制或循环管理。

## 交叉引用

- [[forward-schedule]] — Schedule 对象、`trigger_policy`、`execution` 与全部 API 端点
- [[forward-mode]] — Identity / Template / Channel 三级配置
- [[forward-channel]] — IM 会话入口与结果投递
- [[tools]] — 托管工具与内置工具的区别
- [[deployment]] — Managed Mode 的定时调度对照
- [[ca-billing]] — 定时任务的累积 Credits 消耗

## 来源

- raw/cloud-agents/natural-language-schedule-management.md [official-docs] 2026-08-15
