# SDK 输入输出模型

> SDK 会话的输入有单消息 / 流式两种形态，输出是一条带判别 `type` 的消息流；开启 `includePartialMessages` 还能拿到打字机级别的增量片段，并通过 `AskUserQuestion` 反向向用户提问。

## 概述

SDK 的 IO 模型有三层：**输入**（一次性字符串 vs 异步消息流）、**输出**（`SDKMessage` 判别联合 + 可选 `stream_event` 增量）、**反向输入**（Agent 主动向用户要信息）。三层都跟"是否需要多轮交互"强相关：一次性任务用 `query(prompt=str)` 就够，交互式产品必须走流式输入。

## 详细内容

### 输入模式对照

| 输入方式 | TypeScript | Python |
| --- | --- | --- |
| 单消息 | `query({ prompt: string })` | `query(prompt=str)` |
| 流式 | `query({ prompt: AsyncIterable<SDKUserMessage> })` | 推荐 `QoderSDKClient` |

`SDKUserMessage` 结构：

```typescript
{
  type: 'user',
  message: { role: 'user', content: [{ type: 'text', text: '...' }] },
  parent_tool_use_id: null,
  priority: 'later',        // 'now' | 'next'（默认）| 'later'
  shouldQuery: false,       // false = 只加进上下文，不触发回复
  uuid: userMessageId,      // 取消排队消息 / 文件 rewind 的锚点
}
```

`priority` 三个枚举值：

| 值 | 语义 |
| --- | --- |
| `now` | 停止当前回复，立刻处理这条 |
| `next`（默认） | 排到下一个处理位 |
| `later` | 等当前回复完全结束后再处理 |

Python 侧对应 `client.query(text, priority="now", should_query=False, message_uuid="...")`。

**Python `query()` 的流式限制**：`query()` 也接受 `AsyncIterable[dict]`，但**不能**根据 Agent 回复决定下一条消息、**不能** `interrupt()`、**不能**取消排队消息。要这三个能力必须用 `QoderSDKClient`。

### 会话生命周期操作

| 操作 | TypeScript | Python |
| --- | --- | --- |
| 中断当前回复（不结束会话、不删等待消息） | `q.interrupt()` | `client.interrupt()` |
| 取消一条排队消息（返回 true/false） | `q.cancelAsyncMessage(uuid)` | `client.cancel_async_message(uuid)` |
| 关闭会话 | `q.close()` 或 `options.abortController.abort()` | `async with` 退出，或 `connect()` / `disconnect()` |

### 输出：消息类型分流

消费方应**先按 `message.type` 分支，再按 `subtype` 细分**（只有 `system` 和 `result` 有 subtype）。`SDKMessage` 判别联合包含：

```
assistant | user | user_replay | result | system | stream_event
compact_boundary | status | mcp_status_change | api_retry
hook_started | hook_progress | hook_response
task_started | task_progress | task_notification
session_state_changed | session_title_changed | files_persisted
elicitation_complete | permission_denied | mirror_error
prompt_suggestion | cloud_agent_event
```

`cloud_agent_event`（Python `CloudAgentEventMessage`）**只在 Cloud Agent runtime 下出现**，包的是 Cloud session SSE 的原始事件；那种模式下反而拿不到 `assistant` / `stream_event` 这类本地消息，终态 `result` 由 SDK 根据 `session.status_idle` 合成 —— 详见 [[sdk-cloud-agent]]。

`SDKAssistantMessage` 结构（一次任务可能收到**多条**，因为一次任务含多次模型请求）：

```typescript
{
  type: 'assistant';
  uuid: string;
  session_id: string;
  parent_tool_use_id: string | null;
  request_id?: string;          // 默认不存在，见下
  message: {
    role: 'assistant';
    content: Array<
      | { type: 'text'; text: string }
      | { type: 'tool_use'; id: string; name: string; input: unknown }
      | { type: 'thinking'; thinking: string }
    >;
    usage?: { input_tokens?, output_tokens?, cache_read_input_tokens?,
              cache_creation_input_tokens?, credits?, original_credits?, billable? };
  };
}
```

顶层 `request_id` 默认不下发。要透出需通过 `options.env` 设 `QODER_EXPOSE_REQUEST_ID='true'`（国际版）或 `QODERCN_EXPOSE_REQUEST_ID='true'`（中国版）。该开关**不影响** `usage` 里的 Credits 字段。

### 流式增量输出

启用 `includePartialMessages: true` / `include_partial_messages=True`，会额外收到 `stream_event` 消息（Python 为 `StreamEvent`），三种 delta：

| delta 类型 | 读取字段 | 用途 |
| --- | --- | --- |
| `text_delta` | `delta.text` | 打字机效果 |
| `thinking_delta` | `delta.thinking` | 展示推理过程 |
| `input_json_delta` | `delta.partial_json` | 工具调用入参逐步生成的过程 |

其他可选输出开关：`includeHookEvents`（在消息流里带 hook 生命周期事件）、`promptSuggestions`（每轮 result 后发 `prompt_suggestion`）。

### 反向输入：`AskUserQuestion`

Agent 需要用户决策时会调用内置工具 `AskUserQuestion`，SDK 通过 `canUseTool` 回调把问题交给宿主：

```typescript
type AskUserQuestionRuntimeInput = {
  questions: Array<{
    question: string;
    header: string;
    options: Array<{ label: string; description: string; preview?: string }>;
    multiSelect?: boolean;
  }>;
};
```

约束：一次 **1–4 个问题**，每问 **2–4 个选项**。回答方式是继续返回 `behavior: 'allow'`，把答案放进 `updatedInput`：

```typescript
return {
  behavior: 'allow',
  updatedInput: {
    questions: input.questions,
    answers: {
      // key 必须是完整的 question 原文；多选用 ", " 连接 label
      '要先修哪个模块？': 'auth, billing',
    },
  },
};
```

TS 可用 `toolConfig.askUserQuestion.previewFormat`（`markdown` / `html`）控制预览渲染；**Python 当前没有对应的 `tool_config` 选项**。

回调上下文里的取消信号在 TS 是 `AbortSignal`，在 Python 是 `asyncio.Event | None`。

### 三条容易踩的语义

1. **`canUseTool` 看不到所有工具调用** —— 已 allow / 已 deny 的调用不会触发回调，所以它**不能**用来做完整工具审计日志，那要用 Hooks。
2. **fail closed** —— 运行时发出权限请求但 SDK 没有配回调时，SDK 报错且工具**不执行**。
3. **`bypassPermissions` / `yolo` 下 `AskUserQuestion` 仍然调回调** —— SDK 不会替用户回答问题。

各权限模式对回调触发的影响见 [[sdk-permissions]]。

## 交叉引用

- [[sdk-overview]] — 消息流与控制通道在架构中的位置
- [[sdk-permissions]] — `canUseTool` 触发条件、各 permissionMode 下的回调差异
- [[sdk-session]] — `SDKUserMessage.uuid` 如何作为文件 rewind 锚点
- [[sdk-quickstart]] — 最小可用的消息消费循环
- [[sdk-extensions]] — 用 Hooks 做完整工具审计（`canUseTool` 做不到的那部分）
- [[sdk-model-policy]] — `usage.credits` 与会话级累计的读法
- [[sdk-api-reference]] — `SDKMessage` 全部成员与字段
- [[sdk-cloud-agent]] — `cloud_agent_event` 的字段、turn 隔离与合成 result 的时机
- [[cli-task-tracker]] — `task_started` / `task_progress` 对应的 CLI 任务体系

## 来源

- raw/qodercli/sdk/input-modes.md [official-docs] 2026-08-15
- raw/qodercli/sdk/streaming-output.md [official-docs] 2026-08-15
- raw/qodercli/sdk/user-input.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md [official-docs] 2026-08-15
