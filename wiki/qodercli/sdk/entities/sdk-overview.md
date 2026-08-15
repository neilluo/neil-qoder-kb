# Qoder Agent SDK 总览

> 用代码把 qodercli 当作 Agent 引擎嵌进自己程序的官方 SDK（TypeScript / Python），支持**两种运行后端** —— 默认的本地 bundled qodercli 子进程（JSONL 通信），以及 experimental 的 Qoder Cloud Agent runtime；宿主应用得以完全接管权限、输入输出与扩展装配。

## 概述

Qoder Agent SDK 是 Qoder CLI 的**编程接口层**：宿主应用不再靠人在终端里敲命令，而是通过 `query()` 提交任务、消费消息流、注册回调。SDK 包内已捆绑兼容版本的 qodercli 运行时，正式发布版通常**无需单独安装 CLI**。

同一个 `query()` 有两条执行路径：**默认走本地后端**（拉起 bundled qodercli 子进程）；传入 `experimentalCloudAgent` / `experimental_cloud_agent` 则**改走 Cloud Agent runtime**，agent 与 session 跑在 Qoder Cloud 容器里，本地只负责发请求与消费 SSE 事件流。两条路径的能力面差别很大，详见 [[sdk-cloud-agent]]。

关键定位差异：交互式 CLI 面向人（TUI、slash command、`/agents` 面板），SDK 面向程序（消息流、控制请求、回调）。因此 SDK 有一批 CLI 没有的能力（外置会话存储、进程内 MCP、动态模型回调），也刻意关掉了一批 CLI 能力（内置 skills）。

## 详细内容

### 两种语言的入口对照

|                | TypeScript                      | Python                    |
| -------------- | ------------------------------- | ------------------------- |
| 安装包            | `@qoder-ai/qoder-agent-sdk`     | `qoder-agent-sdk`         |
| 运行环境           | Node.js 18+                     | Python 3.10+              |
| 一次性任务          | `query()`                       | `query()`                 |
| 多轮会话           | 向 `query()` 传入异步消息流             | `QoderSDKClient`          |
| 配置对象           | `Options`                       | `QoderAgentOptions`       |

命名风格陷阱：Python 的**公共 options** 用 snake_case（`allowed_tools`、`permission_mode`），但**协议层结构**沿用线路协议的 camelCase —— `AgentDefinition` 的 `maxTurns` / `disallowedTools` / `initialPrompt`、hooks 输出的 `hookSpecificOutput`、`settings` 的 `skillOverrides` 都是 camelCase。

### 架构分层

```
┌─ 你的应用（SDK Host）─────────────────────────────┐
│  query() / QoderSDKClient                       │
│  ├─ options（认证、工具、权限、模型、会话）          │
│  ├─ 回调（canUseTool、hooks、resolveModel）        │
│  └─ 进程内 MCP server（tool() 定义的普通 async 函数）│
└──────────────┬──────────────────────────────────┘
               │ stdin/stdout JSONL
               │ （Agent 消息 + 控制消息，靠 request_id 关联）
┌──────────────▼──────────────────────────────────┐
│  qodercli 运行时（子进程）                        │
│  Agent 循环 / 工具执行 / 权限管线 / 会话持久化       │
└──────────────┬──────────────────────────────────┘
               ├─▶ Qoder 模型服务
               ├─▶ 文件、Bash、子 Agent
               └─▶ 外部 MCP（stdio / SSE / HTTP）
```

Transport：TypeScript 支持内置 **Process** 和 **Worker** 两种 transport，还可用 `spawnQoderCLIProcess` 自定义 spawn；Python 只有内置 subprocess transport。

### 第二种运行后端：Cloud Agent runtime（experimental）

```
┌─ 你的应用（SDK Host）───────────────────────────┐
│  query({ options: { experimentalCloudAgent } })  │
│  auth 必须是 PAT（access token）                  │
└──────────────┬──────────────────────────────────┘
               │ HTTPS（Cloud OpenAPI）+ SSE（session 事件流）
┌──────────────▼──────────────────────────────────┐
│  Qoder Cloud 容器（environment_id 指定）          │
│  Cloud Agent 循环 / 工具执行 / session 持久化      │
└─────────────────────────────────────────────────┘
```

| 维度 | 本地后端（默认） | Cloud 后端（experimental） |
| --- | --- | --- |
| 执行位置 | 宿主机 qodercli 子进程 | Qoder Cloud 容器（[[environment]]） |
| 通信 | stdin/stdout JSONL + 控制请求 | Cloud OpenAPI + SSE |
| 认证 | PAT / Service Account / 本机登录态 / job token | **仅 PAT**，其余同步报错 |
| Agent 定义 | `options` 的 `agents` / `tools` / `systemPrompt` | Cloud 侧 [[agent]] 实体（`agent.create` / `agent.id`） |
| 会话状态 | 本地 transcript 或外置 `SessionStore` | Cloud [[session]]，凭 `session_id` 跨机器接续 |
| 消息流 | 完整 SDK 消息（`assistant` / `stream_event` / `system`…） | 主要是 `cloud_agent_event` + SDK 合成的 `result` |
| 本地扩展栈 | 全部可用 | **MCP / hooks / plugins / settings / 权限管线 / checkpoint 全部不可用** |

**明确说明（不只是"标了 experimental"）**：Cloud 后端下，本地 CLI 的顶层 option（`model`、`agent`、`mcpServers`、`settings`、`hooks`、`plugins`、权限模式、`enableFileCheckpointing`、`sessionStore`）传入会**同步抛错**而非被忽略；运行时控制方法（`setModel()`、`reloadPlugins()`、MCP OAuth、`accountInfo()`）同样不可用，只剩"迭代消息 + 关闭"。API 形状标注为 unstable，可能在小版本间变化。完整选项表、能力边界与错误码见 [[sdk-cloud-agent]]。

### 启动握手 5 步

1. **选择运行时** —— 解析 bundled binary，或用 `pathToQoderCLIExecutable` 指定；`executable` 可选 `bun` / `deno` / `node`。
2. **启动 SDK 模式** —— 以 SDK 协议模式拉起 qodercli 子进程。
3. **传递认证信息** —— 作为**临时一次性认证载荷**下发，**不写入消息流**，因此不会落到会话 transcript 里。
4. **初始化能力** —— 发 `initialize` 控制请求；SDK 在这一步注册 Hooks、Agents、Skills 策略和进程内 MCP 服务。
5. **发送任务** —— 之后才是第一条用户消息。

上述 5 步只适用于**本地后端**；Cloud 后端没有子进程与 `initialize` 控制请求，取而代之是 Cloud OpenAPI 的 agent/session 创建 + SSE 建连。

TypeScript 独有的 `startup()` 可以把第 1–4 步提前做完拿到 `WarmQuery`（`initializeTimeoutMs` 默认 `60000`），消除首查询的冷启动延迟；每个 `WarmQuery` 只能调用一次 `query()`，用完必须 `close()`。**Python 没有 `startup()` 这个 API**；而 `startup()` 本身**不支持** experimental Cloud Agent runtime（这是 `startup()` 的限制，不是 Python 的限制 —— Python 通过 `options.experimental_cloud_agent` 是**支持** Cloud runtime 的，见 [[sdk-cloud-agent]]）。

### qodercli 内部的 Agent 循环

1. **构造上下文** —— 系统提示 + 会话历史 + 可用工具定义。
2. **请求模型** —— 得到文本 / thinking / tool_use。
3. **授权操作** —— 依次过：工具可用范围（`tools`）→ allow/ask/deny 规则 → 权限回调（`canUseTool`）→ `PreToolUse` Hooks。
4. **执行工具** —— 互不依赖的调用可并发（`readOnlyHint` 是并发调度提示之一）。
5. **带证据继续** —— 工具结果回灌模型。
6. **完成或停止** —— 发出 `result` 消息，或被 `maxTurns` / 中断 / 错误终止。

### SDK 独有能力（CLI 交互模式没有）

| 能力 | 入口 | 价值 |
| --- | --- | --- |
| 外置会话存储 | `sessionStore` / `session_store` | 会话历史写进自己的数据库，跨机器恢复 |
| 进程内 MCP 工具 | `createSdkMcpServer()` / `create_sdk_mcp_server()` | 工具就是宿主进程里的 async 函数，直接访问 host 状态，不起子进程 |
| 编程式权限审批 | `canUseTool` / `permissionPromptToolName` | 把审批接到自己的 UI / 工单系统 |
| 动态模型策略 | `resolveModel` / `resolve_model` | 按 purpose 逐次路由模型、接 BYOK |
| 文件回滚 | `enableFileCheckpointing` + `rewindFiles()` | 程序化撤销本轮文件修改 |
| 预热会话 | `startup()`（仅 TS） | 消除冷启动延迟 |
| 运行时改 MCP 配置 | `set_mcp_servers()` 等（仅 Python） | 不重启会话增删 MCP server |

### SDK 与 CLI 本体的差异边界（重要）

| 边界 | 说明 |
| --- | --- |
| **内置 skills 被强制禁用** | SDK 启动 CLI 时**始终**追加 `--disable-builtin-skills`，`simplify` / `debug` / `security-review` / `quest` / `batch` / `agent-creator` / `hook-config` / `mcp-config` / `skill-creator` 等全部不可用，**没有开关可以打开** |
| **交互辅助型子 Agent 不可用** | `qoder-guide`、`statusline-setup` 不支持 SDK 会话，也不出现在发现结果里 |
| **默认不读磁盘 settings** | `settingSources` / `setting_sources` 默认不扫 user/project/local，等于沙箱起步；不打开的话连用户自己写的 skill 也发现不到 |
| **`bypassPermissions` 需双重确认** | 除 `permissionMode` 外还要显式 `allowDangerouslySkipPermissions: true` |
| **`--disable-slash-commands` 未暴露** | CLI 有此能力，SDK 没有一等 option |
| **Cloud Agent runtime 为 experimental** | `experimentalCloudAgent` / `experimental_cloud_agent` 切换到 Cloud 后端；与 `startup()`、外置会话存储、文件 checkpoint、自定义 transport 互斥；本地扩展栈整体失效，字段可能在小版本间变化 → [[sdk-cloud-agent]] |
| **Python 功能滞后于 TS** | 无 `startup()`、无 `tool_config`、无 `client.supported_skills()`（需读 `get_server_info()['skills']`） |

### 版本与协议兼容

SDK 与 qodercli 之间有协议版本约定，不匹配会抛 `ProtocolVersionMismatchError`；运行时缺少某项能力抛 `UnsupportedCliCapabilityError`（带 `capability` 字段）。生产环境应锁定 SDK 版本并让 CLI 由 SDK 自带，不要混用手动安装的 CLI。

## 交叉引用

- [[sdk-cloud-agent]] — 第二种运行后端：Cloud Agent runtime 的选项、能力边界与错误码
- [[sdk-quickstart]] — 装包、拿 PAT、跑通第一个最小示例
- [[sdk-io-model]] — 输入模式、流式输出、消息类型分流
- [[sdk-session]] — 会话 ID、恢复、分叉、外置存储与文件 checkpoint
- [[sdk-extensions]] — 自定义工具、MCP、Skills、Plugins、Hooks、子 Agent
- [[sdk-permissions]] — 认证三方式与权限管线
- [[sdk-model-policy]] — 模型档位、动态回调与 Credits 用量
- [[sdk-errors]] — Result 错误码、SDK 异常、进程退出码
- [[sdk-api-reference]] — 两种语言 API 并列速查
- [[sdk-integration-scenarios]] — 五种产品形态的选型
- [[cli-quickstart]] — 交互式 CLI 的上手路径（对照 SDK 的编程式上手）
- [[cli-session]] — CLI 本体的会话概念
- [[cli-skill]] — CLI 内置 skill 体系（SDK 中被禁用的那批）
- [[product-family-overview]] — Qoder 产品家族中 CLI 与 SDK 的位置
- [[cli-vs-cloud-agents]] — 本地 CLI 与 Cloud Agents 的取舍
- [[agent]] — Cloud 后端实际驱动的 Cloud Agents Agent 实体
- [[session]] — Cloud 后端的服务端会话实体

## 来源

- raw/qodercli/sdk/overview.md [official-docs] 2026-08-15
- raw/qodercli/sdk/cloud-agent.md [official-docs] 2026-08-15
- raw/qodercli/sdk/how-it-works.md [official-docs] 2026-08-15
- raw/qodercli/sdk/skills.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references.md [official-docs] 2026-08-15
