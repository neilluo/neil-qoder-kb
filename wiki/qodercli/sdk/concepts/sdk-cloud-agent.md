# SDK Cloud Agent Runtime（experimental）

> SDK 的第二种运行后端：传入 `experimentalCloudAgent` / `experimental_cloud_agent` 后，`query()` 不再拉起本地 bundled qodercli，而是把 agent 与 session 跑在 Qoder Cloud 容器里，本地只发请求 + 消费 SSE 事件流；代价是本地扩展体系（MCP / hooks / plugins / settings / 权限管线 / checkpoint）**全部失效**。

## 概述

同一份 `query()` 代码有两条执行路径：默认路径是"本地子进程 + JSONL 协议"，Cloud 路径是"Qoder Cloud OpenAPI + SSE"。切换开关只有一个 option，但它切掉的是**整条本地能力栈** —— Cloud runtime 下 agent 的工具、Skill、MCP 都由 Cloud 侧的 [[agent]] 配置决定，本地传任何 CLI 顶层 option 都会**同步抛错**，而不是被忽略。

选它的理由通常有三个：不想在宿主机管理 qodercli 运行时；需要一个跨进程 / 跨机器长驻复用的 agent 实例；需要把会话上下文留在 Cloud，让多次脚本调用接续同一 session。

> ⚠️ **稳定性警告**：该能力官方标注为 **experimental / unstable**。API 形状（选项结构、事件消息字段、错误码命名）可能在**小版本之间**变化，且未标稳定的字段不承诺兼容。生产链路上使用需锁定 SDK 版本，并把 Cloud 分支与本地分支的适配代码隔开，避免一次升级同时打穿两条路径。

## 详细内容

### 两种运行后端的架构差异

```
本地后端（默认）                       Cloud 后端（experimental）
─────────────────────────────────    ─────────────────────────────────
你的应用                              你的应用
  │ stdin/stdout JSONL                  │ HTTPS（Cloud OpenAPI）
  │（Agent 消息 + 控制消息）              │ + SSE（session 事件流）
  ▼                                    ▼
bundled qodercli 子进程                Qoder Cloud 容器
  Agent 循环 / 工具执行                  Cloud Agent 循环 / 工具执行
  本地权限管线 / Hooks / MCP             Cloud 侧 tools / MCP / Skills
  本地会话 transcript 落盘               Cloud session 持久化
  ▼                                    ▼
本机文件系统 + 本机进程                 容器文件系统 + 挂载的 file 资源
```

| 维度 | 本地后端 | Cloud 后端 |
| --- | --- | --- |
| 执行位置 | 宿主机（bundled 二进制或 `pathToQoderCLIExecutable`） | Qoder Cloud 容器（由 `environment_id` 指定） |
| 通信协议 | stdin/stdout JSONL + 控制请求 | Cloud OpenAPI（请求）+ SSE（事件） |
| 认证方式 | PAT / Service Account / 本机登录态 / job token 均可 | **只接受 PAT**（access token） |
| Agent 定义来源 | `options` 里的 `agents` / `systemPrompt` / `tools` | Cloud 侧 [[agent]] 实体（`agent.create` 或 `agent.id`） |
| 会话状态 | 本地 transcript（或外置 `SessionStore`） | Cloud [[session]] 持久化，凭 `session_id` 跨机器接续 |
| 文件访问面 | 本机 `cwd` + `additionalDirectories` | 容器文件系统 + `resources` 挂载的 [[file]] |
| 消息流形态 | `assistant` / `stream_event` / `system` 等完整 SDK 消息 | 主要是 `cloud_agent_event`（原始 Cloud 事件）+ SDK 合成的 `result` |
| 冷启动 | 有进程启动开销，可用 `startup()` 预热 | 无本地进程，但受 Cloud 容器调度影响；**不支持 `startup()`** |

关键心智模型：**本地后端是"SDK 装配 agent"，Cloud 后端是"SDK 驱动一个已在 Cloud 上定义好的 agent"**。前者的扩展点在你的进程里，后者的扩展点在 Cloud 控制台 / Cloud OpenAPI 上。

### 前置条件

| 项 | 要求 |
| --- | --- |
| Personal Access Token | 在 `qoder.com/account/integrations` 生成；只能用 `accessToken()` / `accessTokenFromEnv()`（Python `access_token()` / `access_token_from_env()`）。传本机登录态或 job token **同步报错** |
| Cloud environment ID | 新建 session 必填，从 Qoder 控制台或管理 API 取，对应 [[environment]] 实体 |

```bash
export QODER_PERSONAL_ACCESS_TOKEN="<your-pat>"
export QODER_CLOUD_AGENT_ENVIRONMENT_ID="<your-env-id>"
```

### 开启方式与选项结构

TS 用 `options.experimentalCloudAgent`，Python 用 `options.experimental_cloud_agent`；两侧类型名都叫 `CloudAgentOptions`，形状一致（TS 用 union 在编译期强制互斥，Python 是 `TypedDict` 在运行时校验）。

```typescript
type CloudAgentOptions =
  | { session: { id: string }; agent?: never; stream?: CloudAgentStreamOptions }
  | { agent: CloudAgentReference; session: { create: CloudSessionCreateParams };
      stream?: CloudAgentStreamOptions };

type CloudAgentReference =
  | { id: string; create?: never }
  | { create: AgentCreateParams; id?: never };
```

**`CloudAgentOptions` 字段表**

| 字段（TS） | 字段（Python） | 类型 | 说明 |
| --- | --- | --- | --- |
| `agent.id` | `agent["id"]` | string | 复用已有 Cloud Agent；与 `agent.create` 互斥 |
| `agent.create` | `agent["create"]` | `AgentCreateParams` | 新建 Cloud Agent；与 `agent.id` 互斥 |
| `session.id` | `session["id"]` | string | 复用已有 Cloud session；此时**不允许再传 `agent`** |
| `session.create` | `session["create"]` | `CloudSessionCreateParams` | 新建 Cloud session；`environment_id` 必填 |
| `stream.afterId` | `stream["after_id"]` | string | SSE replay 起始事件 ID |
| `stream.deltaFlushIntervalMs` | `stream["delta_flush_interval_ms"]` | number | 增量内容合并 / 刷新间隔（毫秒），省略走 SDK 默认 |

> Python 的 `stream` 同时接受 camelCase 别名 `afterId` / `deltaFlushIntervalMs`，运行时自动识别 —— 这是 Python 侧少见的"两种写法都行"的字段。

**三条硬互斥规则（违反即同步抛错，不是运行期失败）**

1. `agent` 的 `id` 与 `create` 互斥。
2. `session` 的 `id` 与 `create` 互斥。
3. 有 `session.id` 时**不能**再传 `agent`（session 创建时已固定 agent 快照）。

**`AgentCreateParams`（新建 Cloud Agent 的请求体）**

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `model` | string | **必填**；`'auto'` / `'ultimate'` / `'performance'` / `'efficient'` / `'lite'` |
| `name` | string | **必填**；人类可读名称 |
| `description` | string \| null | 描述 |
| `system` | string \| null | system prompt |
| `tools` | `Array<{ type: 'agent_toolset_20260401'; enabled_tools?: string[] }>` | 内置工具集；**不传 `tools` = 该 agent 没有工具** |
| `mcp_servers` | `Array<{ name; type: 'url'; url }>` | 仅 URL 形式的 MCP server |
| `skills` | `Array<{ skill_id; type: 'custom' }>` | 只能挂自定义 [[skill]] |
| `metadata` | `Record<string, string>` | 任意 key-value |

`enabled_tools` 白名单只支持 8 个内置工具：`bash`、`write`、`glob`、`web_fetch`、`read`、`edit`、`grep`、`web_search`（对比本地后端的 25 个运行时工具名，见 [[sdk-api-reference]]）。

**`CloudSessionCreateParams`（新建 Cloud session 的请求体）**

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `environment_id` | string | **必填**，容器环境 ID |
| `resources` | `Array<{ type: 'file'; file_id: string; path?: string }>` | 挂载进容器的资源，SDK 侧当前只暴露 `file` |
| `title` | string \| null | 会话标题 |
| `vault_ids` | string[] | 挂载的 [[vault]] ID |
| `memory_store_ids` | string[] | 挂载的 [[memory-store]] ID |

### 第一次调用：建 agent + 建 session

```typescript
import { accessTokenFromEnv, query } from '@qoder-ai/qoder-agent-sdk';

const q = query({
  prompt: 'Summarize this repository in one short paragraph.',
  options: {
    auth: accessTokenFromEnv(),
    experimentalCloudAgent: {
      agent: {
        create: {
          name: 'my-cloud-agent',
          model: 'ultimate',
          system: 'You are a concise code assistant.',
          tools: [{ type: 'agent_toolset_20260401', enabled_tools: ['read', 'glob', 'grep'] }],
        },
      },
      session: {
        create: {
          environment_id: process.env.QODER_CLOUD_AGENT_ENVIRONMENT_ID!,
          title: 'first-cloud-session',
          resources: [{ type: 'file', file_id: 'file_abc123', path: '/workspace/data.json' }],
        },
      },
    },
  },
});

for await (const msg of q) {
  if (msg.type === 'result') console.log('done:', msg.subtype, msg.session_id, msg.result);
}
```

```python
import asyncio, os
from qoder_agent_sdk import QoderAgentOptions, access_token_from_env, query

async def main():
    result = await query(
        prompt="Summarize this repository in one short paragraph.",
        options=QoderAgentOptions(
            auth=access_token_from_env(),
            experimental_cloud_agent={
                "agent": {"create": {
                    "name": "my-cloud-agent",
                    "model": "ultimate",
                    "system": "You are a concise code assistant.",
                    "tools": [{"type": "agent_toolset_20260401",
                               "enabled_tools": ["read", "glob", "grep"]}],
                }},
                "session": {"create": {
                    "environment_id": os.environ["QODER_CLOUD_AGENT_ENVIRONMENT_ID"],
                    "title": "first-cloud-session",
                }},
            },
        ),
    )
    async for msg in result:
        if hasattr(msg, "subtype") and msg.subtype == "success":
            print("done:", msg.result)

asyncio.run(main())
```

从 `result` 消息取 `session_id` 留给后续轮次。复用已有 agent 时把 `agent.create` 换成 `agent: { id: 'agent_xxx' }` 即可。

### 多轮：复用 Cloud session

第二轮**只传 `session: { id }`**，不带 `agent`：

```typescript
const second = query({
  prompt: 'What is my favorite color?',
  options: {
    auth: accessTokenFromEnv(),
    experimentalCloudAgent: { session: { id: sessionId } },
  },
});
```

```python
second = await query(
    prompt="What is my favorite color?",
    options=QoderAgentOptions(
        auth=access_token_from_env(),
        experimental_cloud_agent={"session": {"id": session_id}},
    ),
)
```

上下文由 Cloud 侧保存，所以两轮之间**脚本可以重启、可以换机器** —— 只要 `session_id` 在手。这与本地后端的 `resume` / `continue` 是两套机制：本地靠 transcript 文件（或外置 `SessionStore`），Cloud 靠服务端 session 状态。

**Python `QoderSDKClient` 的 Cloud 用法**：`connect()` 负责创建 / 解析 Cloud session，后续 `query()` 逐轮复用，不用自己追踪 `session_id`：

```python
client = QoderSDKClient(options=QoderAgentOptions(
    auth=access_token_from_env(),
    experimental_cloud_agent={
        "agent": {"create": {"name": "demo", "model": "ultimate"}},
        "session": {"create": {"environment_id": environment_id}},
    },
))
await client.connect("My favorite color is teal. Reply with: noted.")
async for msg in client.receive_messages():
    if isinstance(msg, ResultMessage):
        break

await client.query("What is my favorite color?")     # session 已绑定
async for msg in client.receive_messages():
    if isinstance(msg, ResultMessage):
        print(msg.result)
        break
await client.disconnect()
```

Cloud runtime 下 `client` 只允许"迭代消息 + 关闭"，`set_model()` / `reload_plugins()` / MCP OAuth 等控制方法会抛 `ValueError`。

### 消费事件：`cloud_agent_event`

Cloud 事件不会被翻译成本地的 `assistant` / `stream_event` 消息，而是原样包成一条消息（TS `type: 'cloud_agent_event'` 即 `SDKCloudAgentEventMessage`，Python `CloudAgentEventMessage`）：

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `event` | string | Cloud 事件名，如 `user.message`、`agent.message`、`session.status_idle`（完整事件族见 [[event]]） |
| `id` | string \| null | SSE 流里的事件 ID，可作为 `stream.afterId` 的 replay 起点 |
| `data` | unknown / Any | Cloud 事件 payload，含 `turn_id` 等字段 |
| `uuid` | string | Python 独有：SDK 生成的去重用唯一 ID |
| `session_id` | string | 所属 Cloud session ID |

```typescript
for await (const msg of q) {
  if (msg.type === 'cloud_agent_event') {
    console.log(msg.event, msg.data);
  } else if (msg.type === 'result') {
    console.log('turn end:', msg.subtype);   // 收到当前 turn 的 session.status_idle 后由 SDK 合成
  }
}
```

```python
from qoder_agent_sdk import CloudAgentEventMessage

async for msg in result:
    if isinstance(msg, CloudAgentEventMessage):
        print(msg.event, msg.data)
    elif hasattr(msg, "subtype"):
        print("turn end:", msg.subtype)
```

**turn 隔离**：复用 session 时 SSE 可能先 replay 历史 turn 的事件，SDK 按 `data.turn_id` 隔离 —— 只有**当前 turn** 的 `session.status_idle` 会触发 result 终态，历史事件不会让 query 提前结束。

**异常关闭**：当前 turn 还没拿到终态、SSE 先断开时，SDK 合成一条 error result（`subtype != 'success'`、`is_error: true`），上层按统一路径处理即可。

**终态 result 的字段**

| 字段 | 说明 |
| --- | --- |
| `subtype` | `success` 或错误子类型 |
| `is_error` | 是否异常结束 |
| `session_id` | Cloud session ID（走 create 分支时由 SDK 回填） |
| `result` | 当轮文本回复（多个 text block 会拼接） |
| `usage` / model usage / `total_cost_usd` | 从当前 turn 的 `span.model_request_end.usage` 回填 |

### 能力边界（最容易踩的部分）

**本地后端可用、Cloud 后端不可用**（传入即**同步抛错**，不是静默忽略）：

| 能力 | 入口 |
| --- | --- |
| 顶层模型选择 | `model` / `fallbackModel` / `resolveModel` |
| 本地 agent 定义 | `agent` / `agents`（Cloud 走 `AgentCreateParams`） |
| MCP servers（本地进程 / stdio） | `mcpServers`、`createSdkMcpServer()` 的进程内工具 |
| 磁盘 settings | `settings` / `settingSources` |
| Hooks | `hooks` / `includeHookEvents` |
| Plugins | `plugins` |
| 本地权限管线 | `permissionMode`、`canUseTool`、`allowedTools` / `disallowedTools`、`bypassPermissions` |
| 文件 checkpoint 与回滚 | `enableFileCheckpointing` + `rewindFiles()` |
| 外置会话存储 | `sessionStore` / `session_store` |
| 预热 | `startup()`（TS） |
| 账号信息 | `q.accountInfo()` |
| 运行时控制方法 | `setModel()` / `reloadPlugins()` / MCP OAuth 注入 / `setPermissionMode()` 等；Cloud 下只剩迭代消息与关闭（`q.close()` / `client.disconnect()`） |

**Cloud 后端可用、本地后端没有对等物**：

| 能力 | 说明 |
| --- | --- |
| 跨进程 / 跨机器复用 agent 实例 | agent 由 Cloud 持久化，`agent.id` 到处可用 |
| 服务端 session 上下文 | 脚本重启 / 换机器仍能凭 `session_id` 接续，不需要自己实现 `SessionStore` |
| 容器化执行环境 | 由 [[environment]] 定义镜像与资源，见 [[container-sandbox]] |
| 资源挂载 | `resources` 挂 [[file]]、`vault_ids` 挂凭据、`memory_store_ids` 挂长期记忆 |
| 原始 Cloud 事件流 | 拿到的是 Cloud 侧完整事件（含 span 类事件），比本地消息流更贴近可观测数据 |
| 免本机运行时管理 | 不需要在宿主机解析 / 分发 bundled 二进制 |

**权限模型的迁移含义**（容易被忽略的安全点）：Cloud 后端下，"哪些工具能用"完全由 `AgentCreateParams.tools.enabled_tools` 决定，没有 `canUseTool` 这种**逐次审批**的钩子。也就是说本地那套"运行时人工/程序化批准"退化为"创建时静态白名单"，需要把审批前移到 agent 创建环节，或改用 Cloud 侧的 [[permission-model]]。

### 错误码

| TS code / Python 异常类 | 触发场景 |
| --- | --- |
| `cloud_agent_auth_requires_access_token` / `CloudAgentUnsupportedAuthError` | 用了非 PAT 鉴权（本机登录态 `qodercli_auth()`、`job_token()` 等） |
| `cloud_agent_api_error` / `CloudAgentApiError` | Cloud OpenAPI 返回非 2xx，或 SSE 通道异常；Python 侧带 `status: int`、`message: str` |

这两个都属于 [[sdk-errors]] 里的"第二层 SDK 异常"，与 Result 的数值 `error_code`、qodercli 进程退出码是三套独立编号 —— Cloud 后端下**没有本地子进程，因此第三层退出码不适用**。

### 与 Cloud Agents 产品线的对应关系

Cloud runtime 跑的就是 Cloud Agents 那一套实体，SDK 只是它的一个客户端：

| SDK 概念 | Cloud Agents 实体 | 对应关系 |
| --- | --- | --- |
| `agent.create` / `agent.id` | [[agent]] | 同一实体；SDK 的 `AgentCreateParams` 是 agent create 请求体的**子集** |
| `session.create` / `session.id` | [[session]] | 同一实体；`session_id` 就是 `sess_` 前缀的 Cloud session ID，创建时固定 agent 快照 |
| `session.create.environment_id` | [[environment]] | 指定容器环境，运行沙箱语义见 [[container-sandbox]] |
| `resources[{type:'file'}]` | [[file]] | 先用 Files API 上传拿 `file_id`，再挂载到容器路径 |
| `vault_ids` / `memory_store_ids` | [[vault]] / [[memory-store]] | 凭据与长期记忆挂载 |
| `cloud_agent_event` | [[event]] + [[sse-event-stream]] | SDK 转发的就是 session SSE 流里的公开事件 |
| `stream.afterId` | `Last-Event-ID` | 同一游标语义的两种表达 |
| 合成 result | [[session-lifecycle]] | 依据 `session.status_idle` 判定当轮结束 |

**跨产品口径差异（需要留意，可能是版本时差）**

| 点 | SDK 侧说法 | Cloud Agents 侧说法 | 判断 |
| --- | --- | --- | --- |
| session 创建时挂 memory store | `memory_store_ids: string[]` | [[session]] 记录 `memory_store_ids` 属**旧创建字段、已不支持**，改走 `resources` 里的 `memory_store` | `[disputed]` — 两页并存，落地前请按实际 API 报错为准 |
| session 创建时挂 vault | `vault_ids: string[]` | `vault_ids` 有效（旧名 `vaults` 已废） | 一致 |
| `resources` 可挂类型 | SDK 只暴露 `file` | Cloud 侧支持 `file` / `github_repository` / `memory_store` | SDK 是子集，GitHub 仓库挂载需绕过 SDK 直接调 Cloud API |
| 工具集类型 | 只有 `agent_toolset_20260401` | 另有 `browser_toolset_20260714`（Browser Use Beta）与 `mcp_toolset` | SDK 是子集；Browser Use 需直接用 Cloud API + beta 头 |
| 工具集精细配置 | 只有 `enabled_tools` | 还支持 `disallowed_tools` / `configs[]` | SDK 是子集 |
| model 形态 | 只接受字符串 | 支持 `{id, effort, context_window}` 对象 | SDK 是子集，调 effort / 上下文窗口需直接用 Cloud API |
| SSE 历史回放 | 文档描述"复用 session 时会先 replay 历史事件，SDK 按 `turn_id` 隔离" | **2026-08-24 起不带游标建连不再回放历史**（见 [[sse-event-stream]]） | `[inferred]` — 变更后不传 `stream.afterId` 时应基本收不到历史事件，SDK 的 turn 隔离退化为兜底；需要历史请显式传 `afterId` 或走 List Events |

### 选型速查

| 你的诉求 | 选哪个后端 |
| --- | --- |
| 需要 Hooks / 本地 MCP / 逐次权限审批 / 文件回滚 | 本地后端（Cloud 直接不支持） |
| 需要改宿主机文件、跑本机命令 | 本地后端 |
| 不想在机器上管 qodercli 运行时 | Cloud 后端 |
| 多次脚本调用 / 多端接续同一会话，又不想自建 `SessionStore` | Cloud 后端 |
| 需要 Browser Use、`multiagent`、effort 调档等 Cloud 高级能力 | 直接用 Cloud Agents API（SDK 的 Cloud 分支覆盖不到） |
| 生产关键链路、要求 API 稳定 | 本地后端（Cloud 分支为 experimental） |

## 交叉引用

- [[sdk-overview]] — SDK 两种运行后端的整体架构与 SDK/CLI 差异边界
- [[sdk-session]] — 本地 session 的控制、持久化、回滚，与 Cloud session 的生命周期对照
- [[sdk-api-reference]] — `CloudAgentOptions` 等类型在两语言 API 全表中的位置
- [[sdk-errors]] — Cloud 异常与 Result 错误码、进程退出码的三层关系
- [[sdk-permissions]] — 本地权限管线（Cloud 后端下整体不可用）
- [[sdk-io-model]] — `cloud_agent_event` 在 `SDKMessage` 判别联合中的位置
- [[sdk-model-policy]] — 本地动态模型策略（Cloud 后端下由 agent 的 `model` 固定）
- [[agent]] — Cloud 侧 Agent 配置模板（`AgentCreateParams` 的完整超集）
- [[session]] — Cloud 侧 Session 实体与字段
- [[environment]] — `environment_id` 指向的容器环境
- [[file]] — `resources` 挂载的文件资源
- [[vault]] — `vault_ids` 挂载的凭据
- [[memory-store]] — `memory_store_ids` 指向的长期记忆
- [[event]] — Cloud 事件族与事件名
- [[sse-event-stream]] — SSE 游标、断线重连与 2026-08-24 初始连接行为变更
- [[session-lifecycle]] — `session.status_idle` 等状态迁移
- [[container-sandbox]] — Cloud 容器的隔离与资源语义
- [[permission-model]] — Cloud 侧权限策略（替代本地 `canUseTool`）
- [[cli-vs-cloud-agents]] — 本地 CLI 与 Cloud Agents 的整体取舍

## 来源

- raw/qodercli/sdk/cloud-agent.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-python.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references.md [official-docs] 2026-08-15
- 跨产品口径差异对照 wiki/cloud-agents/entities/session.md、wiki/cloud-agents/concepts/tools.md、wiki/cloud-agents/concepts/sse-event-stream.md [inferred] 2026-08-15
