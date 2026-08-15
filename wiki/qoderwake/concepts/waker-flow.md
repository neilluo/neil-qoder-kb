# WakerFlow（工作流编排）

> QoderWake 的多阶段流程编排引擎——用自然语言生成脚本化画布，把多个 Waker、并行分支和人工确认节点组织成可重复执行、可版本回滚的流程。

## 概述

WakerFlow 用于编排**多角色、多阶段或需要人工确认**的流程，是 2026-08 官方文档新增的第三种任务驱动方式。单个 Waker 定时重复执行固定任务时应使用[[automated-trigger]]（自动任务）；需要中途人工判断、跨 Waker 派发或批量流水线时才用 WakerFlow。

WakerFlow 的核心是一段**脚本**：画布只是脚本解析出的可视化视图，运行表单由脚本的 `meta.inputSchema` 生成，最终交付内容由脚本的 `return` 决定。理解"脚本是唯一事实来源"是排查 WakerFlow 问题的前提。

## 详细内容

### 创建方式：先草稿，再对话生成

当前版本不支持直接手写建流程，必须先建草稿再由对话生成：

1. 主导航「WakerFlow」→「新建 WakerFlow」
2. 在空白工作区描述目标，按 **目标 → 运行输入 → 处理步骤 → 角色分工 → 异常处理 → 输出格式** 依次写清
3. 等待系统生成画布和脚本，打开「脚本」检查输入字段、目标 Waker 和结尾的 `return`
4. 修改顶部名称，在「详情配置」补充用途说明
5. 右上角「运行」做一次手动试运行

生成结果不符合预期时，在左侧定制对话中说明要调整的节点、执行顺序、输入或输出，**一次只调整一类问题**。

**完成判断**：画布已生成阶段和节点；脚本非空；运行表单包含所需字段；每个 Worker 均指向当前环境中存在的 Waker；脚本有明确 `return`。

### 详情页三区域

| 区域 | 主要用途 |
|------|----------|
| WakerFlow | 查看或调整画布、脚本和版本 |
| 执行记录 | 查看运行状态、日志、结果和错误 |
| 详情配置 | 修改说明、触发方式和默认参数 |

右上角「运行」= 手动执行；「添加触发方式」/「管理触发方式」= 配置自动运行。**两者不是同一个操作。**

### 画布节点类型

| 节点 | 含义 |
|------|------|
| Phase | 业务阶段 |
| Worker | 交给 Waker 执行的任务 |
| Parallel / Pipeline | 并行处理或批量多阶段处理 |
| Ask User | 暂停并等待人工输入 |
| Action / 子流程 | 执行动作或调用其他流程 |

画布**不展示**条件分支、异常处理和返回结构——这些以脚本为准。

### 编排能力速查（脚本 API）

| 能力 | 作用 |
|------|------|
| `phase` / `log` | 标记阶段、记录业务日志 |
| `worker` | 派发 Waker 任务并等待结果 |
| `parallel` / `pipeline` | 并行处理或批量多阶段处理 |
| `askUser` | 暂停流程并等待人工输入 |
| `workflow` | 调用另一条 WakerFlow（嵌套） |
| `action` | 执行已声明的 HTTP 或本地动作 |

保存前检查 Waker ID、子流程 ID、Action 地址和本地路径是否属于当前环境；**密钥不得硬编码在脚本中**。

### 输入与输出

- **输入**：`meta.inputSchema` 定义字段类型、说明、默认值、必填项 → 生成运行表单 → 填写值通过 `args` 传入
- **输出**：脚本 `return` 的内容即「最终返回值」
- 对象或数组必须填写合法 JSON；字段缺失、格式错误或类型不匹配时页面会阻止提交
- 脚本未显式 `return` 时运行仍可能成功，但最终返回值为 `null`

### 运行状态机

| 状态 | 含义 | 应采取的动作 |
|------|------|--------------|
| 排队中 / 运行中 | 已创建并正在推进 | 持续不动时检查当前节点和服务状态 |
| 等待输入 | 流程等待人工回答 | 打开问题并提交或跳过 |
| 已完成 | 脚本已结束 | 检查最终返回值是否正确 |
| 失败 / 已终止 | 运行出错或被取消 | 查看失败节点，修复后重试 |

> ⚠️ 「已完成」只说明**脚本**成功结束，不证明业务内容正确；仍需检查最终返回值的字段、数量和证据。
> ⚠️ 「终止」不会撤销已写入文件、已发送消息或已执行的外部动作；「重试」可能复用上一轮已完成的节点——输入或脚本已修改时应重新发起运行。

### 六类信息的来源辨析（最易混淆处）

| 信息 | 来源与含义 | **不是** |
|------|------------|----------|
| 运行配置 | 表单字段及本次填写值 | 最终输出 |
| 业务日志 | 脚本用 `log()` 记录的进度或摘要 | 完整输入和最终结果 |
| Worker Instruction | 单个 Worker 的任务指令 | 整条流程的全部输入 |
| Worker Result | 单个 Worker 的返回值 | Worker 的完整执行过程 |
| 最终返回值 | 脚本 `return` 的内容 | 必然是完整明细（内容由脚本决定） |
| 原始事件 | 阶段、派发、日志、结果、失败等事件流 | Worker 的全量记录 |

页面中相邻的两组「日志」**不等于**"输入配置"和"完整输出"，它们都可能只是脚本主动写入的业务摘要。执行记录中事件右侧的 `+2分33秒` 是**相对流程启动**的时间，不是该条日志的耗时。

查真实结果的入口：

| 需要查看 | 入口 |
|----------|------|
| 单个 Worker 的输入和结果 | 执行记录 → 目标运行 → Phase → Worker → `Instruction / Session / Result / 错误` |
| 整条流程交付 | 运行详情 →「最终返回值」 |
| 全过程诊断 | 运行详情 →「原始事件」，定位最后一个成功事件与第一个失败事件 |

日志编写建议：只记录阶段、数量、关键决策和异常；级别用 `info`/`warn`/`error`；**需要交付的内容必须显式 `return`，不能只写入日志**。

### 自动触发与参数优先级

一条 WakerFlow 可添加多个触发方式（定时、API、GitHub 或页面提供的事件），数量与类型上限以页面提示为准。上线顺序：先手动试运行确认返回值 → 添加触发方式 → 配置默认参数 → 保存启用 → 回执行记录核对触发方式/运行 ID/状态/最终返回值。

参数覆盖链：

```
触发方式中设置的字段值  >  自动运行默认参数  >  脚本默认值
```

同一字段只能选择固定值**或** Payload 映射中的一种。

### 版本与回滚

脚本修改后保存 → 检查画布、运行输入和 `return` → 手动试运行；需要恢复时在「版本历史」中预览并回滚。重要修改前先保留可用版本。

### 底层数据支撑

逆向分析的 7 张 `workflow_*` 表与本页官方描述一一对应，可作为字段级参考：`workflow_definitions`（`script_content` / `meta_json` / `generation_session_id`）、`workflow_runs`（`current_phase` / `parent_run_id` / `retry_source_run_id` / `trigger_source`）、`workflow_events`、`workflow_pending_confirmations`（对应 Ask User）、`workflow_definition_versions`（对应版本历史）、`workflow_run_locks`、`workflow_worker_cache`。详见 [[waker-data-model]]。

## 交叉引用

- [[task-types]] — WakerFlow 是官方三种任务方式之一
- [[task-types-comparison]] — 对话 / 自动 / WakerFlow 选型矩阵
- [[automated-trigger]] — 单 Waker 重复任务的替代方案，与 WakerFlow 共享触发方式概念
- [[waker-qa-specialist]] — 群聊答疑专员自带预置答疑流程（WakerFlow 的内置应用）
- [[waker-task-board]] — 流程产生的任务在任务看板汇总
- [[waker-data-model]] — `workflow_*` 表结构
- [[waker-troubleshooting]] — WakerFlow 卡住/失败/结果不完整的排查步骤
- [[waker-group]] — 群组协作是另一种多 Waker 模式（对话内，非脚本编排）
- [[managed-agents-threading]] — Cloud Agents 的 Coordinator + Child 编排（对比参考）

## 来源

- raw/qoderwake/wakerflow.md [official-docs] 2026-08-15
- raw/qoderwake/overview.md [official-docs] 2026-08-15
- ~/.qoderwake/data/store/qoderwake.sqlite（`workflow_*` 7 张表 schema） [reverse-engineering] 2026-06-30
