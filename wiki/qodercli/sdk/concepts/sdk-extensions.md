# SDK 扩展机制：工具 / MCP / Skills / Plugins / Hooks / 子 Agent

> SDK 有六条扩展通道：自定义工具（进程内 MCP）、外部 MCP server、Skills、Plugins、Hooks、子 Agent；它们各自控制"Agent 能做什么、知道什么、被谁拦、由谁做"。

## 概述

六条通道的定位一句话区分：**工具**给能力、**MCP** 给能力的接入方式、**Skills** 给操作说明、**Plugins** 打包分发一组扩展、**Hooks** 在生命周期节点拦截改写、**子 Agent** 把任务委派给隔离上下文的专门角色。

选型速查：调用宿主进程内的函数 → 进程内 MCP 工具；接已部署的工具集 → 外部 MCP；沉淀可复用操作规范 → Skills；分发一整套 → Plugins；审计 / 脱敏 / 硬拦截 → Hooks；隔离上下文并行处理子任务 → 子 Agent。

## 详细内容

### 1. 内置工具

内置工具由 qodercli 提供，SDK 只负责控制"哪些可见、哪些预授权、哪些禁止"。完整名单：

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

`tools` 省略时，SDK 默认工具面**包含持久化 Task 工具**；传字符串数组则限定；传 `[]` 禁用全部工具。

### 2. 自定义工具（进程内 MCP）

三步：`tool()` 定义 → `createSdkMcpServer()` 装配 → 塞进 `mcpServers`。工具全限定名是 `mcp__{serverName}__{toolName}`。

```typescript
import { createSdkMcpServer, query, tool } from '@qoder-ai/qoder-agent-sdk';
import { z } from 'zod';

const lookupOrder = tool(
  'lookup_order',
  'Look up an order by order ID.',
  { orderId: z.string().describe('Order ID, such as O-1001') },   // Zod raw shape，不是 z.object()
  async ({ orderId }) => {
    const order = await orders.find(orderId);
    if (!order) {
      return { isError: true, content: [{ type: 'text', text: `Order not found: ${orderId}` }] };
    }
    return { content: [{ type: 'text', text: JSON.stringify(order) }] };
  },
  { annotations: { readOnlyHint: true } },
);

const orderTools = createSdkMcpServer({ name: 'orders', tools: [lookupOrder] });

query({
  prompt: 'Check the status of order O-1001.',
  options: {
    auth: accessTokenFromEnv(),
    mcpServers: { orders: orderTools },
    allowedTools: ['mcp__orders__lookup_order'],
  },
});
```

```python
import json
from mcp.types import ToolAnnotations
from qoder_agent_sdk import QoderAgentOptions, create_sdk_mcp_server, qodercli_auth, query, tool

@tool(
    "lookup_order",
    "Look up an order by order ID and return its status as JSON.",
    {"order_id": str},
    annotations=ToolAnnotations(readOnlyHint=True),
)
async def lookup_order(args):
    order = orders.get(args["order_id"])
    if order is None:
        return {"is_error": True,
                "content": [{"type": "text", "text": f"Order not found: {args['order_id']}"}]}
    return {"content": [{"type": "text", "text": json.dumps(order)}]}

order_tools = create_sdk_mcp_server(name="orders", tools=[lookup_order])

options = QoderAgentOptions(
    auth=qodercli_auth(),
    mcp_servers={"orders": order_tools},
    allowed_tools=["mcp__orders__lookup_order"],
)
```

**签名**：

```typescript
function tool<Schema extends ZodRawShape>(
  name: string, description: string, inputSchema: Schema,
  handler: (args: z.infer<ZodObject<Schema>>, extra: unknown) => Promise<CallToolResult>,
  extras?: { annotations?: ToolAnnotations },
): SdkMcpToolDefinition<Schema>;

function createSdkMcpServer(options: {
  name: string; version?: string;   // version 默认 '1.0.0'
  tools?: Array<SdkMcpToolDefinition<any>>;
}): McpSdkServerConfigWithInstance;   // 返回 { type: 'sdk', name, instance }
```

Python：`tool(name, description, input_schema, annotations=None)` / `create_sdk_mcp_server(name, version="1.0.0", tools=None)`。

**Python 三种 schema 写法**：

| 写法 | 适用 | 备注 |
| --- | --- | --- |
| 简单 dict `{"query": Annotated[str, "描述"]}` | 少量简单参数 | **所有 key 都是 required** |
| `TypedDict` + `NotRequired` | 字段多、需可选字段、需复用 | 3.11+ 从 `typing` 导入，3.10 用 `typing_extensions` |
| 完整 JSON Schema dict | 需要 enum、`minimum`/`maximum`、嵌套对象、`pattern`/`format` | 最高表达力 |

类型映射：`str`→string、`int`→integer、`float`→number、`bool`→boolean、`list[str]`→字符串数组、`dict`→对象、`Annotated[T, "..."]`→在 T 上加 `description`。

**annotations 的实际语义（关键差异）**：只有 `readOnlyHint` / `destructiveHint` / `openWorldHint` 被 SDK 消费，且宿主侧读取时**去掉 `Hint` 后缀**（`annotations.readOnly` / `.destructive` / `.openWorld`）。`idempotentHint` 和 `title` 传了不报错但**不被消费**。这三个字段**不进入权限管线、不影响 auto 模式决策**（CLI 视其为 server 自声明的不可验证提示）——要硬性拒绝工具请用白名单或 Hooks。`maxResultSizeChars` 用来放宽默认 **50K** 返回长度限制。

**`CallToolResult` 内容块**：

| 类型 | 形状 | 说明 |
| --- | --- | --- |
| 文本 | `{ type:'text', text }` | 最常用，自然语言或 JSON 字符串 |
| 图片 | `{ type:'image', data, mimeType }` | `data` 是 base64 |
| 音频 | `{ type:'audio', data, mimeType }` | TypeScript |
| 资源链接 | `{ type:'resource_link', uri, name?, description?, mimeType? }` | Python 中降级为文本拼接 |
| 内嵌资源 | `{ type:'resource', resource }` | Python 中文本资源转 `TextContent` |

**错误三条路径**：业务失败显式返回 `isError: true` / `is_error: True`（推荐）；handler 抛异常由 MCP 层转错误结果（模型看到的格式不可控）；Python 还有畸形返回兜底（返回 `None` / 非 dict / 无 `"content"` / 不支持的 content 类型均被包装为错误）。Python 侧注意：顶层 `_meta` **不透传**，错误标记字段名是 `is_error` 而非 `isError`。

Python handler 可声明第二个位置参数拿到 `ToolInvocationContext`，其 `signal` 是 `asyncio.Event`，CLI 取消工具调用时被设置，适合长任务主动停止。

**常见踩坑**：权限配置必须写完整名 `mcp__server__tool`；TS 第三参传 Zod raw shape 而非 `z.object(...)`；Python 简单 dict 全字段 required；handler 必须 `async def`；`readOnlyHint` 不是权限开关；不要造万能工具。

### 3. 外部 MCP 接入

| 方式 | `type` | 进程边界 | 场景 |
| --- | --- | --- | --- |
| In-Process | `'sdk'` | 同进程 | 自定义业务工具，直接访问 host 状态 |
| Stdio | `'stdio'`（可省略） | 子进程 | 已有 MCP 工具包 |
| SSE / HTTP | `'sse'` / `'http'` | 远程 | 远端服务、SaaS、需 OAuth |

```typescript
type McpStdioServerConfig = { type?: 'stdio'; command: string; args?: string[]; env?: Record<string,string>; isProxy?: boolean };
type McpSSEServerConfig   = { type: 'sse';   url: string; headers?: Record<string,string>; isProxy?: boolean };
type McpHttpServerConfig  = { type: 'http';  url: string; headers?: Record<string,string>; isProxy?: boolean };
```

Python 的对应 TypedDict 额外支持 `tools: NotRequired[list[McpServerToolPolicy]]`；`mcp_servers` 还可传 `str` / `pathlib.Path` 指向 JSON 配置文件（SDK 以 `--mcp-config <path>` 透传）。三种方式可混用。

**过滤与状态**：

- `allowedMcpServerNames` / `allowed_mcp_server_names` 只过滤**进程类** server，**不影响 in-process**。
- `strictMcpConfig` / `strict_mcp_config` 拒绝 CLI 加载 `settings.json` / `.mcp.json` 里的额外 MCP。
- `McpServerStatus.status` 6 个枚举：`pending` / `connecting` / `connected` / `failed` / `needs-auth` / `disabled`。
- 控制请求超时 `controlRequestTimeoutMs` / `control_request_timeout_ms` 默认 `60000`，传 `0` 禁用；超时后 SDK 自动发 `control_cancel_request`。
- 不要跨多次 `query()` 复用同一个 server 配置期望共享状态——每次 query 绑定独立 transport；共享状态请放在 handler 闭包外的模块作用域。

**OAuth**（CLI 内置 OAuth 2.0 + PKCE + Dynamic Client Registration RFC 7591）：

| 方法 | 用途 | 调用时机 |
| --- | --- | --- |
| `mcpAuthenticate(name, redirectUri?)` / `mcp_authenticate(...)` | 拉起 OAuth，返回 `{ authUrl?, requiresUserAction }` | 首条用户消息前 |
| `mcpSubmitOAuthCallbackUrl(name, url)` / `mcp_submit_oauth_callback_url(...)` | 提交完整回调 URL | 首条用户消息前 |
| `inject_mcp_token(name, token)`（仅 Python） | 宿主自跑 OAuth 后注入 `OAuthToken` | 首条用户消息前 |
| `mcp_clear_auth(name)`（仅 Python） | 删除 OAuth 凭据（sign out） | 任意时刻 |

Token 存储在系统 Keychain（macOS / Linux Secret Service），回退到 `~/.qoder/mcp-oauth-tokens.json`（0o600 + 跨进程锁）。Python 的 inbound 回调 `on_mcp_oauth_required` 有 4 种返回：`OAuthToken` 或 `{"token": ...}`、`{"callbackUrl": "..."}`、`{"code": "...", "state": "..."}`、`None`（拒绝，server 标 failed）。

**Elicitation**（MCP server → client 方向要信息）：

```typescript
type ElicitationRequest = {
  serverName: string; message: string; mode?: 'form' | 'url'; url?: string;
  elicitationId?: string; requestedSchema?: Record<string, unknown>;
  title?: string; displayName?: string; description?: string;
};
type ElicitationResult = { action: 'accept' | 'decline' | 'cancel'; content?: Record<string, string|number|boolean|string[]> };
```

当前 qodercli 只声明 `elicitation: {}`（等价 form），因此**只有 form 模式真正能抵达 client**。Python 返回 `None` 等价 `{"action": "cancel"}`；未设回调时 SDK 自动答 cancel。**不要在 elicitation 回调里 await 浏览器回跳**（会触发 control 请求超时），URL 模式靠 `system/elicitation_complete` 消息收尾。

**Python 独有的运行时 MCP 方法**（TS 需重启 `query()`）：`set_mcp_servers(servers)`（返回 `{added, removed, errors}`）、`reconnect_mcp_server(name)`、`toggle_mcp_server(name, enabled)`、`inject_mcp_token`、`mcp_clear_auth`、`on_mcp_status_change` 回调。注意会话中途改 MCP 配置或鉴权状态会重建 tools 列表，**破坏 prompt prefix 缓存**。

### 4. Skills

**SDK 强制禁用 CLI 内置 skills**：启动时**始终**追加 `--disable-builtin-skills`，`simplify` / `debug` / `security-review` / `quest` / `batch` / `agent-creator` / `hook-config` / `mcp-config` / `skill-creator` 等都拿不到，发现清单里不会出现 `source: 'built-in'` 的条目，模型系统提示也看不到。**没有开关可以打开**——想要就自己在 plugin / 用户目录 / 项目目录复刻一份 SKILL.md。

会话仍可用的三个 skill 来源：plugin skills（用插件限定名 `plugin:skill`）、用户 / 项目 skills（需显式打开 `settingSources`）、Agent 预加载 skills（`options.agents[name].skills`，只对该子 Agent 生效）。

`options.skills` 取值语义：

| 取值 | 行为 |
| --- | --- |
| 不传 | 用 CLI 默认策略；由于内置已禁，无 settingSources / plugins 时发现清单为空 |
| `'all'` | 允许 `Skill` 工具调用所有已发现 skill，不额外过滤主会话上下文 |
| `['review', 'plugin-a:echo']` | 只有列出的进主会话上下文，并编译成 `Skill(name)` 与 `allowedTools` **合并去重** |
| `[]` | 主会话看不到也不能调用任何 skill |

字符串列表**不改变发现清单**。要连发现清单一起隐藏，用 `settings.skillOverrides`：

| 取值 | 效果 |
| --- | --- |
| `'on'`（默认） | 正常 |
| `'name-only'` | 只露名字，不露描述 |
| `'user-invocable-only'` | 模型看不到，用户仍可 `/name` 触发 |
| `'off'` | 完全隐藏：不进发现清单、不进系统提示、`Skill` 调用被拒 |

key 命名：插件 skill 用 `plugin:skill`，非插件用裸名；匹配先按完整名、缺命中退回裸名。

读取发现清单：TS `await q.initializationResult()` 的 `.skills`；Python 必须用 `QoderSDKClient` 后 `await client.get_server_info()` 取 `["skills"]`（每项 `{name, description, source}`）。Python 流式 `SystemMessage(subtype="init").data["skills"]` 只是**名称列表**，与带元数据的发现清单不是同一结构。

> `options.skills` 是上下文与可见性控制，**不是安全边界** —— skill 文件仍在磁盘上，仍可能被普通文件读取工具访问。

透传但**尚未生效**的字段：`settings.skillListingMaxDescChars`、`settings.skillListingBudgetFraction`（当前 qodercli 未实现 listing 预算控制，传入不报错也不改变行为）。

### 5. Plugins

`options.plugins` 把本地 plugin 目录加载进当前会话，每项转成一个 `--plugin-dir <path>`。插件里的 commands / agents / skills / MCP servers 都参与本次会话的能力发现。

```typescript
const q = query({
  prompt: '...',
  options: { plugins: [{ type: 'local', path: '/path/to/my-plugin' }] },
});
const init = await q.initializationResult();   // commands / agents / skills
const plugins = await q.listPlugins();         // plugin inventory
```

目录布局：

```
my-plugin/
  .qoder-plugin/plugin.json   # 名称、版本、描述
  commands/                   # 出现为 <plugin>:<cmd>
  agents/                     # 出现为 <plugin>:<agent>
  skills/<name>/SKILL.md      # 注册为 plugin:skill
  .mcp.json                   # 由 CLI 启动并纳入 MCP 状态
```

**SDK 不校验路径**：不存在的 `--plugin-dir` 在 SDK 模式下被**静默忽略**，会话仍正常初始化；损坏的 frontmatter / `.mcp.json` 不阻断 init，损坏的命令不出现在 init 响应里。唯一的显式诊断手段是 reload 后的 `error_count`。

Session-scoped 覆盖：通过 `options.plugins` 加载的本地 plugin 与已安装插件同名时，本次会话优先用本地版本，**不影响用户全局安装状态** —— 这是插件开发 / 调试 / 灰度的主要手段。

运行时重载 `reloadPlugins()` / `reload_plugins()`：

```typescript
type SDKControlReloadPluginsResponse = {
  commands: Array<{ name: string; description?: string; argumentHint?: string }>;
  agents: Array<{ name: string; description?: string }>;
  plugins: Array<{ name: string; path: string; source?: string }>;
  mcpServers: Array<Record<string, unknown>>;
  error_count: number;   // 本次 reload 加载失败的 plugin 数
};
```

Python 中 `reload_plugins()` **只在 `QoderSDKClient` 流式模式下有意义**（一次性 `query()` 没有运行时控制通道）。

`listPlugins()` / `list_plugins()` 返回 `PluginDetails[]`：`id`、`name`、`source`、`path`、`version`、`scope`、`enabled`、`canDisable`，以及按 `skills` / `agents` / `mcpServers` / `commands` / `hooks` 分类的 `resources`。**展示 plugin inventory 要用这个方法**，不要读初始化结果里的 `plugins` 字段。

相关 settings：`enabledPlugins`（启用状态）、`pluginConfigs`（为插件提供 MCP server 替换等配置）。

已知限制：某些 qodercli 版本下 plugin 的 commands / agents / MCP 正常出现，但 **plugin skills 可能不在发现清单里**（CLI 侧发现链路问题）；若 reload 返回 `this._plugins` 相关内部错误需升级 qodercli。

### 6. Hooks

15 个生命周期事件：

| 事件 | 触发时机 | 可控行为 |
| --- | --- | --- |
| `PreToolUse` | 工具调用前 | 拦截 / 放行 / 修改输入 |
| `PostToolUse` | 工具执行成功后 | 审计 / 注入上下文 / 覆盖输出 |
| `PostToolUseFailure` | 工具执行失败后 | 错误处理 / 日志 |
| `UserPromptSubmit` | 用户 prompt 发送前 | 注入上下文 / 拦截 |
| `SessionStart` | 会话开始 | 初始化 / 注入上下文 |
| `SessionEnd` | 会话结束 | 清理 / 日志 |
| `Stop` | AI 停止生成时 | 阻止停止，强制继续 |
| `SubagentStart` / `SubagentStop` | 子 Agent 启停 | 观察 / 日志 |
| `PreCompact` / `PostCompact` | 上下文压缩前后 | 观察 / 日志 |
| `CwdChanged` | 工作目录变更 | 观察 / 日志 |
| `InstructionsLoaded` | 指令文件加载 | 观察 / 日志 |
| `FileChanged` | 文件创建 / 修改 / 删除 | 观察 / 日志 |
| `PermissionRequest` | 权限申请时 | 自动批准 / 拒绝 |

配置与 matcher（正则匹配 `tool_name`，TS 用 JS 正则、Python 用 `re`）：

```typescript
options: {
  hooks: {
    PreToolUse: [
      { matcher: 'Bash', hooks: [bashAuditHook] },
      { matcher: 'File.*|Write|Edit', hooks: [fileAuditHook] },
      { hooks: [generalLogHook] },              // 无 matcher = 所有工具
    ],
  },
}
```

```python
from qoder_agent_sdk import HookMatcher
hooks={
    "PreToolUse": [
        HookMatcher(matcher="Bash", hooks=[bash_audit]),
        HookMatcher(hooks=[general_log]),
    ],
}
```

回调签名：

```typescript
type HookCallback = (
  input: HookInput, toolUseID: string | undefined, options: { signal: AbortSignal },
) => Promise<HookJSONOutput>;
```

```python
HookCallback = Callable[[HookInput, str | None, HookContext], Awaitable[HookJSONOutput]]
```

输入通用字段：`hook_event_name`、`session_id`、`transcript_path`、`cwd`，加事件专属字段（如 `PreToolUse` 的 `tool_name` / `tool_input`，`PostToolUse` 的 `tool_response`）。

输出控制字段：`continue: false`（Python `continue_`，序列化为 `"continue"`）终止会话；`decision: "block"` + `reason` 阻止工具执行或阻止 AI 停止；`hookSpecificOutput` 带事件专属输出（`updatedInput` 改工具入参、`updatedToolOutput` 覆盖工具输出、`additionalContext` 注入上下文）。

安全拦截示例（`PreToolUse` 硬 deny）：

```typescript
const securityHook: HookCallback = async (input) => {
  if (input.hook_event_name !== 'PreToolUse') return {};
  if (input.tool_name === 'Bash') {
    const cmd = String((input.tool_input as any)?.command ?? '');
    if (cmd.includes('rm -rf')) {
      return { hookSpecificOutput: {
        hookEventName: 'PreToolUse',
        permissionDecision: 'deny',
        permissionDecisionReason: 'Destructive delete operations are not allowed',
      }};
    }
  }
  return {};
};
```

**冲突与顺序规则**：

- `continue: false` **只对** `PreToolUse`、`PostToolUse`、`PostToolUseFailure`、`UserPromptSubmit`、`Stop`、`SubagentStop` 有效；观察类事件（`SessionEnd`、`CwdChanged` 等）会忽略。
- 多个 hook 返回冲突 `decision` 时，**`deny` / `block` 优先**（最严格生效）。
- 多个 hook 都设 `updatedToolOutput` 时，**最后一个非空值**生效；要链式转换（先脱敏再裁剪）必须写在**同一个回调内**按顺序执行。
- Hook 回调应尽快返回，避免阻塞 Agent 执行。

典型用途：`PostToolUse` 里脱敏 AK/Token（正则替换 `LTAI|AKID` 前缀与 `Bearer` 串）、裁剪超长 Bash 输出（保留头 8K + 尾 4K）、写审计日志。

### 7. 子 Agent

常见内置子 Agent（随 CLI 版本变化，用 `q.supportedAgents()` / `client.supported_agents()` 读实际可用）：

| 名称 | 用途 |
| --- | --- |
| `general-purpose` | 通用：搜索代码、研究复杂问题、多步骤任务 |
| `Explore` | 只读代码探索：查文件、搜关键字、理解结构 |
| `Plan` | 只读规划：设计方案、识别关键文件、分析取舍 |

注意名称**大小写敏感**（`Explore`、`Plan` 大写开头）。`qoder-guide` 和 `statusline-setup` 是交互式 CLI 辅助型，**不支持 SDK 会话**也不出现在返回结果里。

`options.agent`（单数）= 让某个子 Agent 定义作为**主会话角色**运行；`options.agents`（复数）= 注册本次会话可委派的子 Agent。

`AgentDefinition` 字段：

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `description` | `string` | 是 | 给模型看的**路由说明**，决定会不会被调用 |
| `prompt` | `string` | 是 | 子 Agent 的系统提示词，决定被调用后怎么做 |
| `tools` | `string[]` | 否 | 工具白名单，配置后只能用列出的 |
| `disallowedTools` | `string[]` | 否 | 工具黑名单 |
| `model` | `string` | 否 | `'inherit'` / `'auto'` / `'lite'` / `'efficient'` / `'performance'` / `'ultimate'` |
| `maxTurns` | `number` | 否 | 轮次硬上限 |
| `effort` | `EffortLevel` | 否 | `'low'` / `'medium'` / `'high'` / `'max'` |
| `permissionMode` | `PermissionMode` | 否 | 子 Agent 内部工具调用的权限模式 |
| `skills` | `string[]` | 否 | 预加载到该子 Agent 上下文的 skill |
| `mcpServers` | `AgentMcpServerSpec[]` | 否 | 给子 Agent 限定或增加 MCP server |
| `initialPrompt` | `string` | 否 | 首轮自动输入，**仅当该 Agent 通过 `options.agent` 成为主会话角色时生效** |

> **Python 注意**：`AgentDefinition` 字段名是协议风格 **camelCase**（`disallowedTools`、`maxTurns`、`initialPrompt`、`permissionMode`），不是 snake_case。

```typescript
query({
  prompt: 'Use the code-reviewer agent to review the authentication module.',
  options: {
    allowedTools: ['Agent'],           // 委派路径必须预授权
    agents: {
      'code-reviewer': {
        description: 'Reviews code for correctness, security issues, and maintainability problems.',
        prompt: 'You are a code review specialist. Sort findings by severity and include file paths.',
        tools: ['Read', 'Grep', 'Glob'],   // 它改不了文件、执行不了命令
      },
    },
  },
});
```

```python
from qoder_agent_sdk import AgentDefinition, QoderAgentOptions
options = QoderAgentOptions(
    allowed_tools=["Agent"],
    agents={
        "code-reviewer": AgentDefinition(
            description="Reviews code for correctness, security issues, and maintainability problems.",
            prompt="You are a code review specialist. Sort findings by severity.",
            tools=["Read", "Grep", "Glob"],
            model="performance",
            effort="high",
            maxTurns=10,
        ),
    },
)
```

**模型 / 推理 / 轮次的调参顺序**：先写清 `description` 和 `prompt`，再依次考虑 `model`（长期固定任务的能力与成本档位）→ `effort`（同模型下的推理预算）→ `maxTurns`（失控探索的硬上限）。常见组合：快速问答 `efficient` + `low` + `maxTurns: 3`；只读探索 `auto`/`inherit` + `medium`；代码 / 安全审查 `performance` + `high`；复杂系统设计 `ultimate` + `high`/`max`。

**上下文隔离边界**：

| 子 Agent 能看到 | 看不到 |
| --- | --- |
| 自己的 `prompt` | 父会话完整对话历史 |
| 主会话通过 `Agent` 工具传入的任务 prompt | 父会话的中间工具结果 |
| 自己可用的工具定义 | 未传给它的父会话私有推理过程 |
| 按配置预加载的 skills | 其他 Agent 的中间上下文 |

父会话传信息的**唯一主要通道**是委派时的任务 prompt——需要文件路径、错误信息、业务背景就必须显式写进去。父会话收到的是子 Agent 的**最终返回**，不是它每一步的工具调用，这正是上下文隔离的价值。

**常见踩坑**：子 Agent 的 `tools` / `disallowedTools` 只作用于自己，**不继承**主会话的裁剪；委派依赖主会话的 `Agent` 工具（用 `options.tools` 限定时也要包含 `Agent`）；**子 Agent 不能再生成子 Agent**，不要把 `Agent` 放进它的 `tools`；不要在 `options.agents` 里重复定义同名内置 Agent（除非有意覆盖）；`initialPrompt` 作为被委派子 Agent 时会被忽略。子 Agent 权限回调里的 ID 在 TS 是 `context.agentID`、Python 是 `context.agent_id`。

## 交叉引用

- [[sdk-overview]] — 扩展在启动握手第 4 步被注册的时机
- [[sdk-permissions]] — `tools` vs `allowedTools` 的可见性 / 预授权之分，MCP tool policy
- [[sdk-io-model]] — `AskUserQuestion` 与 Elicitation 的差异（谁向谁提问）
- [[sdk-model-policy]] — 子 Agent `model` 档位与 `purpose: 'subagent'` 路由
- [[sdk-errors]] — Hook 阻止执行（错误码 48716）与工具错误的区分
- [[sdk-api-reference]] — `tool()`、`AgentDefinition`、`HookEvent` 完整类型
- [[sdk-integration-scenarios]] — 领域工作流场景下六条通道怎么组合
- [[cli-tool-mcp]] — CLI 本体的工具与 MCP 配置
- [[cli-skill]] — CLI skill 体系（含被 SDK 禁用的内置 skill 清单）
- [[cli-plugin]] — CLI 插件的安装与分发
- [[cli-hook-system]] — CLI 侧 hook 配置方式（settings 文件 vs SDK 回调）
- [[cli-subagent]] — CLI 子 Agent 定义与 `/agents`
- [[cli-command-system]] — 插件贡献的 slash command 在 CLI 侧的形态

## 来源

- raw/qodercli/sdk/tools.md [official-docs] 2026-08-15
- raw/qodercli/sdk/mcp.md [official-docs] 2026-08-15
- raw/qodercli/sdk/skills.md [official-docs] 2026-08-15
- raw/qodercli/sdk/plugins.md [official-docs] 2026-08-15
- raw/qodercli/sdk/hooks.md [official-docs] 2026-08-15
- raw/qodercli/sdk/agents.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md [official-docs] 2026-08-15
