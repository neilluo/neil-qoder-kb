# SDK References

Qoder Agent SDK 提供 TypeScript 和 Python 两个语言版本。两个 SDK 的能力面一致，但 API 签名、类型定义和命名风格各自遵循所在语言的习惯（TypeScript 为 camelCase，Python 公共 options 为 snake\_case）。完整 API 参考按语言分开维护：

<div id="按语言查看" />

## 按语言查看

| 语言         | 参考页                                                              | 包名                          |
| ---------- | ---------------------------------------------------------------- | --------------------------- |
| TypeScript | [SDK References - TypeScript](/zh/cli/sdk/references-typescript) | `@qoder-ai/qoder-agent-sdk` |
| Python     | [SDK References - Python](/zh/cli/sdk/references-python)         | `qoder-agent-sdk`           |

<div id="命名对照" />

## 命名对照

两个 SDK 的核心 API 对照如下，方便跨语言迁移：

| 能力                 | TypeScript                      | Python                       |
| ------------------ | ------------------------------- | ---------------------------- |
| 一次性查询              | `query()`                       | `query()`                    |
| 流式输入               | `query()` + 异步消息流               | `QoderSDKClient`             |
| 会话 options         | `Options`（`query({ options })`） | `QoderAgentOptions`          |
| 认证：环境变量 PAT        | `accessTokenFromEnv()`          | `access_token_from_env()`    |
| 认证：直接传 PAT         | `accessToken()`                 | `access_token()`             |
| 认证：Service Account | `serviceAccount()`              | `service_account()`          |
| 认证：本机登录态           | `qodercliAuth()`                | `qodercli_auth()`            |
| 自定义工具              | `tool()`                        | `@tool()` 装饰器                |
| 进程内 MCP server     | `createSdkMcpServer()`          | `create_sdk_mcp_server()`    |
| 权限回调               | `canUseTool`                    | `can_use_tool`               |
| 中断当前回复             | `q.interrupt()`                 | `client.interrupt()`         |
| 文件回滚               | `q.rewindFiles()`               | `client.rewind_files()`      |
| MCP 状态查询           | `q.mcpServerStatus()`           | `client.get_mcp_status()`    |
| 初始化结果              | `q.initializationResult()`      | `client.get_server_info()`   |
| 上下文用量              | `q.getContextUsage()`           | `client.get_context_usage()` |
| 账号与会话用量            | `q.getUsageInfo()`              | `client.get_usage_info()`    |

> 注意：Python 的 `AgentDefinition`、hooks 输出、settings 等协议层结构沿用线路协议的 camelCase 字段名（如 `maxTurns`、`hookSpecificOutput`），与公共 options 的 snake\_case 不同，详见各功能页说明。

<div id="功能文档" />

## 功能文档

各功能页已合并双语言示例，可在代码块内切换 TypeScript / Python：

- [快速开始](/zh/cli/sdk/quick-start)
- [SDK 认证](/zh/cli/sdk/authentication)
- [输入模式](/zh/cli/sdk/input-modes) / [会话控制](/zh/cli/sdk/session-control) / [外置会话存储](/zh/cli/sdk/session-storage)
- [流式输出](/zh/cli/sdk/streaming-output) / [成本和用量](/zh/cli/sdk/cost-usage) / [模型选择](/zh/cli/sdk/model-policy) / [文件快照与回滚](/zh/cli/sdk/checkpoint)
- [工具](/zh/cli/sdk/tools) / [MCP 集成](/zh/cli/sdk/mcp) / [权限控制](/zh/cli/sdk/permissions) / [审批与用户输入](/zh/cli/sdk/user-input) / [Hooks](/zh/cli/sdk/hooks)
- [子 Agent](/zh/cli/sdk/agents) / [Skills](/zh/cli/sdk/skills) / [Plugins](/zh/cli/sdk/plugins)
- [Cloud Agent（experimental）](/zh/cli/sdk/cloud-agent)
