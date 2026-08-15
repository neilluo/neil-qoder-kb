# 流式输出

默认情况下，模型一轮回复要等完整产出后才作为整段消息送达。启用流式输出后，SDK 在生成过程中持续推送细粒度增量片段，可以做打字机效果，或单独渲染推理过程、工具调用过程。

<div id="启用" />

## 启用

在 options 里启用 partial messages（TypeScript 为 `includePartialMessages`，Python 为 `include_partial_messages`）：

<CodeGroup>
  ```typescript TypeScript
  import { qodercliAuth, query } from '@qoder-ai/qoder-agent-sdk';

  const q = query({
    prompt: 'Write a short analysis report',
    options: {
      auth: qodercliAuth(),
      includePartialMessages: true,
    },
  });
  ```

  ```python Python
  from qoder_agent_sdk import QoderAgentOptions, access_token_from_env, query

  options = QoderAgentOptions(
      auth=access_token_from_env(),
      include_partial_messages=True,
  )

  async for msg in query(prompt="Write a short analysis report", options=options):
      ...
  ```
</CodeGroup>

<div id="打字机效果" />

## 打字机效果

模型生成的文本以增量片段连续到达，逐片打印就是打字机效果：

<CodeGroup>
  ```typescript TypeScript
  for await (const msg of q) {
    if (msg.type === 'stream_event') {
      const delta = msg.event.delta;
      if (delta?.type === 'text_delta') {
        process.stdout.write(delta.text);
      }
    }
  }
  ```

  ```python Python
  import sys

  from qoder_agent_sdk import StreamEvent

  async for msg in query(prompt="...", options=options):
      if isinstance(msg, StreamEvent):
          delta = msg.event.get("delta")
          if delta and delta.get("type") == "text_delta":
              sys.stdout.write(delta["text"])
              sys.stdout.flush()
  ```
</CodeGroup>

<div id="推理过程" />

## 推理过程

推理类模型在正式回复前会产出"思考"片段：

<CodeGroup>
  ```typescript TypeScript
  if (delta?.type === 'thinking_delta') {
    process.stdout.write(delta.thinking);
  }
  ```

  ```python Python
  if isinstance(msg, StreamEvent):
      delta = msg.event.get("delta")
      if delta and delta.get("type") == "thinking_delta":
          sys.stdout.write(delta["thinking"])
          sys.stdout.flush()
  ```
</CodeGroup>

<div id="工具调用入参" />

## 工具调用入参

工具调用的参数也是逐步生成的，例如可以拿来在 UI 里实时渲染模型正在写入的文件内容：

<CodeGroup>
  ```typescript TypeScript
  if (delta?.type === 'input_json_delta') {
    process.stdout.write(delta.partial_json);
  }
  ```

  ```python Python
  if isinstance(msg, StreamEvent):
      delta = msg.event.get("delta")
      if delta and delta.get("type") == "input_json_delta":
          sys.stdout.write(delta["partial_json"])
          sys.stdout.flush()
  ```
</CodeGroup>

完整事件结构见 [SDK References](/zh/cli/sdk/references)。
