# SDK API 速查（TypeScript / Python 对照）

> 两种语言并列的 API 对照表：核心入口、认证、会话管理、运行时方法、`Options` 全字段、内置工具名，以及两侧**不对等**的部分（TS 独有 / Python 独有 / 命名不一致）。

## 概述

TS 与 Python SDK 的能力**大体对称但不完全一致**：入口函数都叫 `query()`，但 TS 用 camelCase、Python 用 snake_case；多轮会话 TS 靠异步消息流、Python 靠 `QoderSDKClient`。

真正的坑在三处：**同一能力名字不一样**（`continue` vs `continue_conversation`）、**只有一边有**（`startup()` 只有 TS，`set_mcp_servers()` 只有 Python）、**同一字段大小写不一致**（`modelUsage` vs `model_usage`）。本页把这三类全部列出来。

## 详细内容

### 核心能力对照

| 能力 | TypeScript | Python |
| --- | --- | --- |
| 一次性查询 | `query()` | `query()` |
| 流式输入 | `query()` + 异步消息流 | `QoderSDKClient` |
| 会话 options | `Options` | `QoderAgentOptions` |
| 认证：环境变量 PAT | `accessTokenFromEnv()` | `access_token_from_env()` |
| 认证：直接传 PAT | `accessToken()` | `access_token()` |
| 认证：Service Account | `serviceAccount()` | `service_account()` |
| 认证：本机登录态 | `qodercliAuth()` | `qodercli_auth()` |
| 自定义工具 | `tool()` | `@tool()` 装饰器 |
| 进程内 MCP server | `createSdkMcpServer()` | `create_sdk_mcp_server()` |
| 权限回调 | `canUseTool` | `can_use_tool` |
| 中断当前回复 | `q.interrupt()` | `client.interrupt()` |
| 文件回滚 | `q.rewindFiles()` | `client.rewind_files()` |
| MCP 状态查询 | `q.mcpServerStatus()` | `client.get_mcp_status()` |
| 初始化结果 | `q.initializationResult()` | `client.get_server_info()` |
| 账号与会话用量 | `q.getUsageInfo()` | `client.get_usage_info()` |

### 运行时方法完整对照

| 作用 | TypeScript | Python |
| --- | --- | --- |
| 中断当前轮次 | `q.interrupt()` | `client.interrupt()` |
| 取消已排队的异步消息 | `q.cancelAsyncMessage(uuid)` | `client.cancel_async_message(uuid)` |
| 初始化 / server 信息 | `q.initializationResult()` | `client.get_server_info()` |
| 账号信息 | `q.accountInfo()` | — |
| 列出已加载插件 | `q.listPlugins()` | `client.list_plugins()` |
| 重新扫描 plugin 资源 | `q.reloadPlugins()` | `client.reload_plugins()`（**仅 `QoderSDKClient` streaming 模式**） |
| 可用 Agent 列表 | `q.supportedAgents()` | `client.supported_agents()` |
| 切换模型 | `q.setModel()` | `client.set_model()` |
| 可用模型列表 | `q.getAvailableModels()` | `client.get_available_models()` |
| BYOK 提供方列表 | `q.listByokProviders()` | `client.list_byok_providers()` |
| 用量信息 | `q.getUsageInfo()` | `client.get_usage_info()` |
| 切换权限模式 | `q.setPermissionMode()` | `client.set_permission_mode()` |
| 设置代理 | — | `client.set_proxy()` |
| 连接 / 断开 | （由迭代生命周期管理） | `client.connect()` / `client.disconnect()` |
| 接收消息 | `for await (const m of q)` | `client.receive_messages()` / `client.receive_response()` |

Python 侧另有 `client.apply_flag_settings()`。返回类型：`get_server_info()` → `SDKControlInitializeResponse | None`；`list_plugins()` / `listPlugins()` → `PluginDetails[]`；`cancel_async_message()` → `bool`。

Python 的 `reload_plugins()` **只在 `QoderSDKClient`（streaming）模式下有意义** —— 一次性的 `query()` 流没有运行时控制 channel。

### 会话管理函数（命名差异最大的一组）

TS 是**动词式全局函数**，Python 是 **`_from_store` / `_via_store` 后缀函数**：

| 作用 | TypeScript | Python | 外置存储要求 |
| --- | --- | --- | --- |
| 按最近更新列出会话 | `listSessions()` | `list_sessions_from_store()` | `listSessions` / `list_sessions` |
| 读单个会话元数据 | `getSessionInfo()` | `get_session_info_from_store()` | `load` |
| 读当前有效对话链 | `getSessionMessages()` | `get_session_messages_from_store()` | `load` |
| 改标题 | `renameSession()` | `rename_session_via_store()` | `append` |
| 改标签 | `tagSession()` | `tag_session_via_store()` | `append` |
| 从历史分叉新会话 | `forkSession()` | `fork_session_via_store()` | `load` + `append` |
| 列出子 Agent ID | `listSubagents()` | `list_subagents_from_store()` | `listSubkeys` / `list_subkeys` |
| 读某子 Agent 消息 | `getSubagentMessages()` | `get_subagent_messages_from_store()` | `load`（有 `listSubkeys` 时会用） |
| 删除会话及子数据 | `deleteSession()` | `delete_session_via_store()` | `delete`；**未实现时不删除外置数据** |
| 本地会话导入外置存储 | `importSessionToStore()` | `import_session_to_store()` | `append` |

TS 侧这些 option 类型都含 `dir` 和 `sessionStore`；列表与消息函数支持 `limit` / `offset` 分页；`listSessions` 读本地会话时支持 `includeWorktrees`；`forkSession` 额外支持 `upToMessageId` 和 `title`；`getSessionMessages` 支持 `includeSystemMessages`。

`importSessionToStore()` 的 `includeSubagents` 默认 `true`，`batchSize` 默认 `500`。

### `Options`（TS）/ `QoderAgentOptions`（Python）字段对照

**认证与权限**

| TypeScript | Python | 默认值 | 说明 |
| --- | --- | --- | --- |
| `auth` | `auth` | `undefined` / `None` | **`query()` 必传** |
| — | `on_auth_expired` | `None` | 认证过期回调，每会话最多触发一次 |
| `tools` | `tools` | `undefined` | 工具集合；省略时含持久化 Task 工具，空数组禁用全部 |
| `allowedTools` | `allowed_tools` | `[]` | 预授权白名单（**不控可见性**） |
| `disallowedTools` | `disallowed_tools` | `[]` | 黑名单，**优先级最高** |
| `canUseTool` | `can_use_tool` | `undefined` | 权限回调 |
| `permissionMode` | `permission_mode` | `'default'` | 见 [[sdk-permissions]] |
| `allowDangerouslySkipPermissions` | `allow_dangerously_skip_permissions` | `false` | 配 `bypassPermissions` 使用 |
| `permissionPromptToolName` | `permission_prompt_tool_name` | `undefined` | 与 `canUseTool` **互斥** |
| `additionalDirectories` | **`add_dirs`** | `[]` | 命名不一致 |

**模型**

| TypeScript | Python | 默认值 |
| --- | --- | --- |
| `model` | `model` | CLI 默认（`auto`/`ultimate`/`performance`/`efficient`/`lite`） |
| `fallbackModel` | **（未列出）** | `undefined` |
| `resolveModel` | `resolve_model` | `undefined` |
| `resolveModelTimeoutMs` | `resolve_model_timeout_ms` | `500` |

**会话**

| TypeScript | Python | 默认值 |
| --- | --- | --- |
| `sessionId` | `session_id` | 自动生成 |
| `resume` | `resume` | `undefined` |
| **`continue`** | **`continue_conversation`** | `false` |
| `forkSession` | `fork_session` | `false` |
| `resumeSessionAt` | **（未列出）** | `undefined` |
| `persistSession` | **（未列出）** | `true`；设 `sessionStore` 时不能为 `false` |
| `sessionStore` | `session_store` | `undefined` |
| `sessionStoreFlush` | `session_store_flush` | `'batched'` |
| `loadTimeoutMs` | `load_timeout_ms` | `60000` |
| `enableFileCheckpointing` | `enable_file_checkpointing` | `false` |
| `maxTurns` | `max_turns` | `undefined` |

**扩展与消息流**

| TypeScript | Python | 默认值 |
| --- | --- | --- |
| `mcpServers` | `mcp_servers` | `{}` |
| — | **`allowed_mcp_server_names`** | `[]` |
| `strictMcpConfig` | `strict_mcp_config` | `false` |
| `hooks` | `hooks` | `{}` |
| `agents` / `agent` | `agents` / `agent` | `undefined` |
| `plugins` | `plugins` | `[]` |
| `skills` | `skills` | `undefined` |
| `systemPrompt` | `system_prompt` | `undefined` |
| `settings` | `settings` | `undefined` |
| `settingSources` | `setting_sources` | CLI 默认（传 `[]` 跳过 user/project/local） |
| `includePartialMessages` | `include_partial_messages` | `false` |
| `includeHookEvents` | **（未列出）** | `false` |
| `promptSuggestions` | **（未列出）** | `false` |
| `toolConfig` | **（未列入字段表）** | `undefined` |

**进程与运行时**

| TypeScript | Python | 默认值 |
| --- | --- | --- |
| `cwd` | `cwd` | `process.cwd()` / `None` |
| `env` | `env` | `process.env` / `{}` |
| `proxy` | `proxy` | `undefined` |
| **`pathToQoderCLIExecutable`** | **`cli_path`** | 自动解析 bundled binary |
| `extraArgs` | `extra_args` | `{}` |
| `abortController` | **（未列出）** | `undefined` |
| `executable` / `executableArgs` | **（未列出）** | 自动检测 / `[]` |
| `spawnQoderCLIProcess` | **（未列出）** | `undefined` |
| `experimentalCloudAgent` | `experimental_cloud_agent` | `undefined`（**experimental**，两侧都有） |

`env` 里可传 `QODER_CONFIG_DIR` 改用户数据目录。`proxy` 支持 `http://`、`https://`、`socks5://`、`socks://`。

### Cloud Agent runtime API（experimental，两侧对等）

开关、类型、事件消息、异常在 TS / Python 两侧**都存在**，形状一致（TS 用 union 类型强制互斥，Python 用 `TypedDict` + 运行时校验）；完整用法与能力边界见 [[sdk-cloud-agent]]。

| 作用 | TypeScript | Python |
| --- | --- | --- |
| 开关字段 | `options.experimentalCloudAgent` | `options.experimental_cloud_agent` |
| 选项类型 | `CloudAgentOptions` | `CloudAgentOptions`（TypedDict） |
| agent 引用 | `CloudAgentReference`（`{id}` \| `{create}`） | `agent["id"]` / `agent["create"]` |
| 新建 agent 参数 | `AgentCreateParams` | `AgentCreateParams`（Cloud） |
| 新建 session 参数 | `CloudSessionCreateParams` | `CloudSessionCreateParams` |
| session 挂载资源 | 内联 `{ type: 'file'; file_id; path? }` | `CloudSessionResource` = `BetaManagedAgentsFileResourceParams` |
| 内置工具集 | 内联 `{ type: 'agent_toolset_20260401'; enabled_tools? }` | `BetaManagedAgentsAgentToolset20260401Params` |
| MCP server 参数 | 内联 `{ name; type: 'url'; url }` | `BetaManagedAgentsURLMCPServerParams` |
| Skill 参数 | 内联 `{ skill_id; type: 'custom' }` | `BetaManagedAgentsCustomSkillParams` |
| SSE 选项 | `CloudAgentStreamOptions`（`afterId` / `deltaFlushIntervalMs`） | `CloudAgentStreamOptions`（`after_id` / `delta_flush_interval_ms`，**也接受 camelCase 别名**） |
| 事件消息 | `SDKCloudAgentEventMessage`（`type: 'cloud_agent_event'`） | `CloudAgentEventMessage`（dataclass，多一个 `uuid` 字段） |
| 非 PAT 鉴权异常 | code `cloud_agent_auth_requires_access_token` | `CloudAgentUnsupportedAuthError` |
| API / SSE 异常 | code `cloud_agent_api_error` | `CloudAgentApiError`（`status`、`message`） |
| 关闭 | `q.close()` | `client.disconnect()` |

**`AgentCreateParams` 必填 / 可选**：`model`、`name` 必填；`description`、`system`、`tools`、`mcp_servers`、`skills`、`metadata` 可选。模型取值 `auto` / `ultimate` / `performance` / `efficient` / `lite`（**只接字符串**，不支持 Cloud 侧的 `{id, effort, context_window}` 对象）。

**`CloudSessionCreateParams`**：`environment_id` **必填**；`resources`（仅 `file`）、`title`、`vault_ids`、`memory_store_ids` 可选。

**Cloud 侧内置工具白名单（8 个，小写）**：`bash`、`write`、`glob`、`web_fetch`、`read`、`edit`、`grep`、`web_search` —— 与下文本地后端的 25 个大驼峰工具名是**两套不同的命名与范围**，不可互传。

**Cloud 后端下不可用的本页 API**（传入 / 调用会同步报错）：`model` / `fallbackModel` / `resolveModel`、`agent` / `agents`、`mcpServers`、`settings` / `settingSources`、`hooks`、`plugins`、`permissionMode` / `canUseTool` / `allowedTools` / `disallowedTools`、`enableFileCheckpointing` + `rewindFiles()`、`sessionStore` 及全部外置存储管理函数、`startup()`、`accountInfo()`、`setModel()` / `reloadPlugins()` / `setPermissionMode()` / MCP 运行时管理方法。

### TypeScript 独有 API

| API | 作用 | 关键约束 |
| --- | --- | --- |
| `startup()` | 预热出 `WarmQuery`，降低首次响应延迟 | `initializeTimeoutMs` 默认 `60000`；**每个 `WarmQuery` 只能 `query()` 一次**；**必须 `close()`**；**不支持 experimental Cloud Agent**（限制来自 `startup()` 本身，不是 Cloud runtime 在 TS 不可用） |
| `resolveSettings()` | 解析磁盘 settings，返回 `ResolvedSettings` | 优先级 user < project < local；`effective` **不含** runtime 默认值、env 展开、工作区信任 |
| `q.accountInfo()` | 账号信息 | — |
| `options.toolConfig` | 内置工具行为配置 | — |
| `options.spawnQoderCLIProcess` | 自定义进程 spawn（含 Worker transport 场景） | — |

### Python 独有 API

MCP 运行时管理是 Python 侧明显更强的一块：

| API | 作用 |
| --- | --- |
| `client.set_mcp_servers()` | 运行时替换 MCP server 配置 |
| `client.reconnect_mcp_server()` | 重连指定 MCP server |
| `client.toggle_mcp_server()` | 启用 / 停用某个 MCP server |
| `client.inject_mcp_token()` | 注入 MCP OAuth token |
| `client.mcp_clear_auth()` | 清除 MCP 认证态 |
| `on_mcp_status_change` | MCP 状态变更回调 |
| `client.set_proxy()` | 运行时改代理 |
| `client.list_plugins()` | 列出已加载插件 |
| `client.apply_flag_settings()` | 应用 flag settings |

### 内置工具运行时名（25 个）

用于 `tools`、`allowedTools`、`disallowedTools`、`canUseTool`、hooks matcher、Agent 工具白名单：

| 分类 | 工具名 |
| --- | --- |
| 命令执行 | `Bash` |
| 文件操作 | `Read`、`Edit`、`Write` |
| 搜索 | `Glob`、`Grep` |
| 网络 | `WebFetch`、`WebSearch` |
| Agent | `Agent` |
| 交互 | `AskUserQuestion` |
| Notebook | `NotebookEdit` |
| 持久化任务 | `TaskCreate`、`TaskGet`、`TaskUpdate`、`TaskList` |
| 后台任务 | `TaskOutput`、`TaskStop` |
| 计划 / worktree | `ExitPlanMode`、`EnterWorktree`、`ExitWorktree` |
| 配置 | `Config` |
| 待办回退 | `TodoWrite`（`QODER_FEATURE_TASKS=false` 时替换持久化 Task 工具） |
| MCP 资源 | `ListMcpResources`、`ReadMcpResource` |
| MCP 调用 | `Mcp` |

自定义 MCP 工具全限定名：`mcp__{serverName}__{toolName}`。

### 大小写陷阱速查

| 位置 | TypeScript | Python |
| --- | --- | --- |
| Result 消息按模型用量 | **`modelUsage`**（camelCase） | `model_usage` |
| `getUsageInfo().session` 按模型用量 | **`model_usage`**（snake_case！） | `model_usage` |
| 会话累计 Credits | `total_credits`（两处都是 snake） | `total_credits` |
| `ModelPolicyResult.parameters` 键 | **camelCase**（`reasoningEffort`） | **camelCase**（同 TS，不随语言变） |
| 子 Agent ID（权限上下文） | `context.agentID` | `context.agent_id` |
| 模型回调超时字段 | `timeoutMs` | `timeout_ms` |
| 进程退出码字段 | `exitCode`（另有 `signal`） | `exit_code` |

### 类型定义索引

会话：`SessionStore`、`SessionStoreFlush` / `SessionStoreFlushMode`、`InMemorySessionStore`、`SDKSessionInfo`、`SessionMessage`、`ForkSessionResult`。
配置：`Settings`、`SettingSource`、`ToolConfig`、`SDKControlInitializeResponse`、`AccountInfo`、`AuthOptions`、`ServiceAccountTokenResult`。
Agent：`AgentDefinition`、`AgentInfo`。
模型：`ModelPolicyProvider`、`ModelPolicyContext`、`QoderModelPurpose`、`ModelPolicyResult`、`CustomModel`、`BYOKProviderInfo`、`ModelInfo`、`ModelContextConfig`、`ModelThinkingConfig`、`ModelPromotion`、`ServerModelJson`、`UsageInfo`、`ModelPolicyTimeoutError`。
权限：`CanUseTool`、`PermissionMode`、`PermissionResult`、`PermissionUpdate`、`PermissionRuleValue`。
扩展：`McpServerConfig`、`SdkPluginConfig`、`PluginDetails`、`CallToolResult`。
Hooks：`HookEvent`、`HookCallback`、`HookCallbackMatcher` / `HookMatcher`、`BaseHookInput`、`HookJSONOutput`、`PreToolUseHookInput`、`PostToolUseHookInput`。
TS 独有：`StartupParams`、`WarmQuery`、`ResolveSettingsOptions`、`ResolvedSettings`。
Cloud Agent（experimental，两侧均有）：`CloudAgentOptions`、`CloudAgentReference`（TS）/ `CloudSessionReference`（Python）、`AgentCreateParams`、`CloudSessionCreateParams`、`CloudSessionResource`、`CloudAgentStreamOptions`、`SDKCloudAgentEventMessage`（TS）/ `CloudAgentEventMessage`（Python）、`CloudAgentUnsupportedAuthError`、`CloudAgentApiError`。

## 交叉引用

- [[sdk-overview]] — 架构、两种运行后端与 SDK/CLI 差异边界
- [[sdk-cloud-agent]] — Cloud Agent runtime 的完整用法、能力边界与与 Cloud Agents 的对应关系
- [[sdk-quickstart]] — 这些 API 的最小可用调用方式
- [[sdk-session]] — 会话管理函数与 `SessionStore` 方法的对应关系
- [[sdk-io-model]] — `SDKMessage` 判别联合与流式片段类型
- [[sdk-permissions]] — `AuthOptions`、`PermissionMode`、`PermissionResult` 语义
- [[sdk-extensions]] — `tool()`、`createSdkMcpServer()`、`AgentDefinition`、Hooks 用法
- [[sdk-model-policy]] — `ModelPolicyProvider` 与 `UsageInfo` 字段语义
- [[sdk-errors]] — 异常类与错误码
- [[cli-reference-index]] — CLI 本体的命令与配置索引

## 来源

- raw/qodercli/sdk/references.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-python.md [official-docs] 2026-08-15
- raw/qodercli/sdk/cloud-agent.md [official-docs] 2026-08-15
