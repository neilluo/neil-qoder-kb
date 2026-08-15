# 会话控制

SDK 默认每次调用（TypeScript 的 `query()`）或连接（Python 的 `QoderSDKClient`）启动一个全新的会话。通过 options 里几个字段，可以指定会话 ID、恢复历史会话、或从已有会话分叉。

<div id="概念" />

## 概念

一个 session 对应 CLI 端持久化的一条对话历史（含上下文、工具调用记录、压缩边界等），由 UUID 标识。系统消息 `init` 里包含本次的 `session_id`，也是后续 resume / fork 的锚点。

下面示例中的认证方式也可以替换成你项目里使用的其他认证方式，参见 [SDK 认证](/zh/cli/sdk/authentication)。

<div id="新建会话" />

## 新建会话

<div id="默认" />

### 默认

不传任何会话相关字段，每次新建：

<CodeGroup>
  ```typescript TypeScript
  import { accessTokenFromEnv, query } from '@qoder-ai/qoder-agent-sdk';

  const q = query({
    prompt: 'Hello',
    options: { auth: accessTokenFromEnv() },
  });
  ```

  ```python Python
  from qoder_agent_sdk import QoderAgentOptions, QoderSDKClient, qodercli_auth

  options = QoderAgentOptions(auth=qodercli_auth())

  async with QoderSDKClient(options=options) as client:
      await client.query("Hello")
      async for msg in client.receive_response():
          ...
  ```
</CodeGroup>

<div id="指定-session-id" />

<div id="指定sessionid" />

### 指定 session ID

让调用方决定 session 的 UUID（适合宿主自己管理 session 索引）：

<CodeGroup>
  ```typescript TypeScript
  import { randomUUID } from 'node:crypto';

  const sessionId = randomUUID();
  const q = query({
    prompt: 'Hello',
    options: {
      auth: accessTokenFromEnv(),
      sessionId,
    },
  });
  ```

  ```python Python
  import uuid

  session_id = str(uuid.uuid4())

  options = QoderAgentOptions(
      auth=qodercli_auth(),
      session_id=session_id,
  )

  async with QoderSDKClient(options=options) as client:
      await client.query("Hello")
      async for msg in client.receive_response():
          ...
  ```
</CodeGroup>

<div id="恢复会话" />

## 恢复会话

<div id="按-id-恢复" />

<div id="按id恢复" />

### 按 ID 恢复

<CodeGroup>
  ```typescript TypeScript
  const q = query({
    prompt: 'Continue the previous conversation',
    options: {
      auth: accessTokenFromEnv(),
      resume: 'previous-session-id',
    },
  });
  ```

  ```python Python
  options = QoderAgentOptions(
      auth=qodercli_auth(),
      resume="previous-session-id",
  )

  async with QoderSDKClient(options=options) as client:
      await client.query("Continue the previous conversation")
      async for msg in client.receive_response():
          ...
  ```
</CodeGroup>

<div id="恢复最近一次" />

### 恢复最近一次

不知道 session ID 时，用 `continue: true`（TypeScript）/ `continue_conversation=True`（Python）接上最近修改过的会话：

<CodeGroup>
  ```typescript TypeScript
  const q = query({
    prompt: 'Continue',
    options: {
      auth: accessTokenFromEnv(),
      continue: true,
    },
  });
  ```

  ```python Python
  options = QoderAgentOptions(
      auth=qodercli_auth(),
      continue_conversation=True,
  )

  async with QoderSDKClient(options=options) as client:
      await client.query("Continue")
      async for msg in client.receive_response():
          ...
  ```
</CodeGroup>

`resume` 和 `continue`（Python 中为 `continue_conversation`）不要同时传。

<div id="分叉会话" />

## 分叉会话

从已有会话派生一条新会话，保留原上下文但获得新的 session ID。原会话不受影响：

<CodeGroup>
  ```typescript TypeScript
  const q = query({
    prompt: 'Based on the prior context, explore a different direction',
    options: {
      auth: accessTokenFromEnv(),
      resume: 'source-session-id',
      forkSession: true,
    },
  });
  ```

  ```python Python
  options = QoderAgentOptions(
      auth=qodercli_auth(),
      resume="source-session-id",
      fork_session=True,
  )

  async with QoderSDKClient(options=options) as client:
      await client.query("Based on the prior context, explore a different direction")
      async for msg in client.receive_response():
          ...
  ```
</CodeGroup>

要给分叉后的新会话指定 ID：

<CodeGroup>
  ```typescript TypeScript
  options: {
    auth: accessTokenFromEnv(),
    resume: 'source-session-id',
    forkSession: true,
    sessionId: 'my-new-session-id',
  }
  ```

  ```python Python
  options = QoderAgentOptions(
      auth=qodercli_auth(),
      resume="source-session-id",
      fork_session=True,
      session_id="my-new-session-id",
  )
  ```
</CodeGroup>

<div id="字段速查" />

## 字段速查

| 字段（TypeScript / Python）              | 类型                 | 行为                                   |
| ------------------------------------ | ------------------ | ------------------------------------ |
| `sessionId` / `session_id`           | `string` / `str`   | 单独使用：用此 ID 新建；与 fork 字段同用：分叉后新会话的 ID |
| `resume` / `resume`                  | `string` / `str`   | 要恢复的 session ID                      |
| `continue` / `continue_conversation` | `boolean` / `bool` | `true` 表示恢复最近一次会话                    |
| `forkSession` / `fork_session`       | `boolean` / `bool` | 配合 `resume` 使用，分叉而非接续                |

<div id="拿到当前-session-id" />

<div id="拿到当前sessionid" />

## 拿到当前 session ID

监听 `init` 系统消息；Python 中 `ResultMessage` 也带 `session_id`，两者都可以用来记账：

<CodeGroup>
  ```typescript TypeScript
  for await (const msg of q) {
    if (msg.type === 'system' && msg.subtype === 'init') {
      console.log('session_id:', msg.session_id);
    }
  }
  ```

  ```python Python
  from qoder_agent_sdk import ResultMessage, SystemMessage

  current_session_id = None

  async with QoderSDKClient(options=options) as client:
      await client.query("Hello")
      async for msg in client.receive_response():
          if isinstance(msg, SystemMessage) and msg.subtype == "init":
              current_session_id = msg.data["session_id"]
              print(f"session: {current_session_id}")
          elif isinstance(msg, ResultMessage):
              current_session_id = msg.session_id
  ```
</CodeGroup>

<div id="用户数据目录" />

## 用户数据目录

用户数据目录用于存放会话历史、资源和日志等 CLI 用户级数据。通过 `options.env` 设置 `QODER_CONFIG_DIR`，可以指定该目录：

<CodeGroup>
  ```typescript TypeScript
  import { accessTokenFromEnv, query } from '@qoder-ai/qoder-agent-sdk';

  const q = query({
    prompt: 'Analyze this repository',
    options: {
      auth: accessTokenFromEnv(),
      env: {
        ...process.env,
        QODER_CONFIG_DIR: '/var/lib/my-agent/qoder',
      },
    },
  });
  ```

  ```python Python
  from qoder_agent_sdk import QoderAgentOptions, access_token_from_env

  options = QoderAgentOptions(
      auth=access_token_from_env(),
      env={"QODER_CONFIG_DIR": "/var/lib/my-agent/qoder"},
  )
  ```
</CodeGroup>
