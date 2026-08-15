# SDK 典型集成场景

> 五种产品形态（批处理 / 交互工具 / 后端服务 / 人工审批 / 领域扩展）各自的推荐入口、能力组合与运行边界，外加一份上线前检查清单。

## 概述

集成方式由三个问题决定：**任务开始后是否还需要继续输入**、**工具操作是否需要外部决策**、**会话是否需要跨进程或跨机器恢复**。三个答案分别把你导向流式输入、权限回调、外置会话存储。

选错入口的代价很实际：用单次 `query()` 做聊天助手就没法追问；后端服务用本机登录态认证在容器里根本起不来。

## 详细内容

### 快速选择

```text
任务
 |
 +-- 一次输入即可完成 --------> query() 单次任务
 +-- 需要追问或动态补充 ------> TypeScript 异步消息流
 |                              Python QoderSDKClient
 +-- 操作需要外部审批 --------> canUseTool / can_use_tool + Hooks
 +-- 会话需要跨实例恢复 ------> sessionStore / session_store + resume
 `-- 需要访问业务系统 --------> MCP 工具、Skills 或自定义 Agent
```

| 产品形态 | 推荐入口 | 重点能力 |
| --- | --- | --- |
| 批处理脚本、CI 任务 | `query()` + 字符串任务 | `cwd`、工具范围、非交互权限、Result |
| 交互式开发工具 | TS 异步消息流；Python `QoderSDKClient` | 流式输出、追加输入、中断、会话 ID |
| 后端 API 或任务服务 | 每个任务创建或恢复会话 | 服务认证、并发控制、外置会话存储 |
| 带人工审批的自动化 | `canUseTool` / `can_use_tool` | allow/deny 规则、审批 UI、Hooks |
| 领域工作流 | MCP、Skills、Agents、Plugins | 业务工具、领域指令、可复用能力包 |

### 场景一：批处理脚本与 CI

代码检查、测试补全、迁移报告、文档生成 —— 一个明确输入、一个最终结果。字符串调 `query()`，完成即结束会话。

推荐配置：

- **认证**用 PAT 或 Service Account，**不依赖开发机登录态**。
- **显式设置 `cwd`**，让文件与命令操作落在本次任务的工作区。
- **报告类任务只开 `Read` / `Glob` / `Grep`**；需要改动时才加 `Edit` / `Write` / `Bash`。
- **后台任务弹不出确认界面** —— 用明确 allow/deny 规则配 `dontAsk`（未预授权直接拒绝）；`acceptEdits` 适合允许修改受控工作区的任务。
- **消息流必须消费到 Result**，按 `subtype`、`errors` 和可用的 `error_code` 判定结果。

跳过全部权限检查（`bypassPermissions`）**只适合已由容器、临时工作区或同等机制完成隔离的环境**。

### 场景二：交互式开发工具

聊天式代码助手、IDE 功能、内部研发门户 —— 任务开始后要继续收输入，并实时展示 Agent 文本、工具活动与状态。

| 语言 | 入口 |
| --- | --- |
| TypeScript | 给 `query()` 传 `AsyncIterable<SDKUserMessage>` |
| Python | `QoderSDKClient` 建会话 → `query()` 发消息 → `receive_response()` 收每轮输出 |

- 流式事件驱动界面更新；`interrupt()` 停当前轮次。
- **每个产品会话保存对应 `session_id`**：延续历史用 `resume`，保留原分支用 fork。
- 运行中新增的输入要**明确处理时机**：立即改变方向 / 下一时机处理 / 当前轮次结束后处理（对应 `priority` 语义，见 [[sdk-io-model]]）。

### 场景三：后端 API 与任务服务

一次 HTTP 请求、队列消息或定时任务 → 一个 Agent 会话。

```text
HTTP API / Queue
       |
       v
应用服务 -----> Agent SDK -----> qodercli
   |                              |
   +-- 会话索引或外置存储          +-- 工作区与命令
   `-- 日志、超时和取消            `-- Qoder 模型服务
```

**关键约束**：每个活动会话由**一个本地 qodercli 进程**承载 —— 并发上限要同时算进程数、模型请求、文件系统和命令执行资源，不能只按 HTTP 并发估算。

- 运行环境必须**允许启动 qodercli 子进程**，并提供工作目录、命令与依赖。
- 自动化服务用**显式凭据**（Service Account）；本机登录态只适合开发工作站。
- 请求与 `session_id` 建**稳定映射**。单实例可用本地会话；**多实例、容器或临时磁盘环境必须用 `sessionStore` / `session_store` 镜像会话**。
- 跨实例恢复时各实例要用**一致的项目目录语义**和可访问的项目内容。
- 流式接口可直接转发 Agent 事件；异步任务只存进度与最终 Result。
- **超时要触发 `interrupt()` 或关闭会话**，并保留错误与进程诊断信息。

### 场景四：带人工审批的工作流

权限分静态边界与运行时决策，四层顺序：

1. **`tools`** 决定本次会话**可见**的工具。
2. **`allowedTools`** / **`disallowedTools`** 定义预授权与禁止项。
3. **`canUseTool`** 接收未预授权的工具请求，返回 allow 或 deny。
4. **Hooks** 在工具执行前后校验、审计、告警。

```text
Agent 提出工具调用
        |
        v
静态规则 ----拒绝----> 返回拒绝结果
        |
       待审批
        v
产品 UI / 策略服务
   | allow         | deny
   v               v
执行工具        返回拒绝结果
```

审批请求应展示**工具名、关键参数、影响范围、会话上下文**。无人值守任务必须设**明确的拒绝策略和超时**，否则会话会无限等待。

审批与 Hook **不替代**工作区隔离和凭据最小权限 —— 三者是叠加的，不是互相替换的。

### 场景五：接入业务工具与领域能力

| 目标 | 推荐能力 | 适合内容 |
| --- | --- | --- |
| 调用宿主进程中的函数 | 进程内 MCP 工具 | 数据查询、工单操作、内部 API 封装 |
| 连接已有工具服务 | 外部 MCP Server | 已独立部署的标准化工具集合 |
| 提供可复用操作说明 | Skills | 团队规范、排障流程、交付模板 |
| 定义专门角色 | Agents | 代码审查、测试分析、迁移规划等职责 |
| 分发一组扩展 | Plugins | Skills、Agents、MCP 和命令的组合 |

三条设计纪律：

- 工具输入用**明确的结构化字段**；返回值**只包含完成任务所需的数据**（省 token 也省泄露面）。
- **业务凭据保留在工具实现或宿主服务中**，不拼接进任务文本 —— 任务文本会进模型上下文。
- **写操作继续走权限规则或审批回调**，不因为"是自己写的工具"就绕过。

配置细节见 [[sdk-extensions]]。

### 上线检查清单

| 项 | 检查内容 |
| --- | --- |
| **运行环境** | qodercli 可启动；`cwd` 指向正确且隔离的工作区；所需命令与依赖可用 |
| **认证** | 凭据由环境变量或密钥服务注入；日志和任务文本不含密钥 |
| **权限** | 工具集合最小权限；后台任务不依赖无法完成的交互确认 |
| **生命周期** | 消息流消费到 Result；超时、中断、进程退出、应用关闭都有处理路径 |
| **会话** | 需恢复时保存 `session_id`；多实例环境配共享会话存储 |
| **并发** | 按活动 qodercli 进程、工作区、模型请求、工具资源**共同**规划容量 |
| **可观测性** | 记录 Result、工具活动与必要诊断；过滤凭据与敏感业务数据 |
| **版本** | 用 SDK 随包运行时；指定外部 qodercli 路径时保持版本兼容 |

版本项对应 `pathToQoderCLIExecutable` —— 混用手动安装的 CLI 容易触发 `ProtocolVersionMismatchError` 或 `UnsupportedCliCapabilityError`（见 [[sdk-errors]]）。

## 交叉引用

- [[sdk-quickstart]] — 跑通第一个任务
- [[sdk-overview]] — 进程、通信与 Agent 循环
- [[sdk-io-model]] — 流式输入与追加输入的处理时机
- [[sdk-session]] — `session_id`、`resume`、fork 与外置会话存储
- [[sdk-permissions]] — 权限四层顺序与审批回调
- [[sdk-extensions]] — MCP / Skills / Agents / Plugins 具体配置
- [[sdk-model-policy]] — 后端服务的成本熔断
- [[sdk-api-reference]] — 各选项的准确名称与类型
- [[cli-cloud-remote]] — CLI 侧的远程与云端执行方式

## 来源

- raw/qodercli/sdk/integration-scenarios.md [official-docs] 2026-08-15
- raw/qodercli/sdk/how-it-works.md [official-docs] 2026-08-15
- raw/qodercli/sdk/permissions.md [official-docs] 2026-08-15
- raw/qodercli/sdk/session-storage.md [official-docs] 2026-08-15
