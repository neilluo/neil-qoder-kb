# SDK 快速上手

> 从零跑通第一个 Qoder Agent SDK 程序：装包 → 配 PAT → 调 `query()` → 分流消息流，TypeScript 与 Python 两套最小可用示例。

## 概述

SDK 的最小闭环只有三件事：**装包**（`@qoder-ai/qoder-agent-sdk` 或 `qoder-agent-sdk`）、**配认证**（`options.auth` 是 `query()` 的必传项）、**遍历消息流**（`assistant` 拿输出、`result` 拿结局）。

两种语言的入口函数同名都叫 `query()`；差别在 Python 用 `isinstance()` 判类型，TS 用 `message.type` 判别联合。

## 详细内容

### 前置条件与安装

| 语言 | 运行时要求 | 安装 |
| --- | --- | --- |
| TypeScript | Node.js **18+** | `npm install @qoder-ai/qoder-agent-sdk` |
| Python | Python **3.10+** | `pip install qoder-agent-sdk` |

Python 侧示例用 `anyio` 驱动异步入口（`anyio.run(main)`）。

### 配置 PAT

到 **qoder.com/account/integrations** 生成 Personal Access Token —— **生成后立即复制，页面关闭无法再次查看**。

```bash
export QODER_PERSONAL_ACCESS_TOKEN="<your-qoder-personal-access-token>"
```

`QODER_PERSONAL_ACCESS_TOKEN` 是默认环境变量名。SDK 在启动 qodercli **之前**读取它，把解析后的 access token 写进一次性 auth payload —— 所以**不需要**再通过 `options.env` 传 PAT。若显式提供了 `options.env`，SDK 会**优先**从其中读取同名变量。

不要把 PAT 硬编码进仓库。自定义变量名、Service Account、复用本机 qodercli 登录态见 [[sdk-permissions]]。

### 最小认证片段

```typescript
import { accessTokenFromEnv, query } from '@qoder-ai/qoder-agent-sdk';

const stream = query({
  prompt: 'Hello',
  options: {
    auth: accessTokenFromEnv(),
  },
});
```

```python
from qoder_agent_sdk import QoderAgentOptions, access_token_from_env, query

options = QoderAgentOptions(auth=access_token_from_env())

async for message in query(prompt="Hello", options=options):
    print(message)
```

### 完整最小可用示例（TypeScript）

存为 `agent.mjs`，`node agent.mjs` 运行：

```typescript
import { accessTokenFromEnv, query } from '@qoder-ai/qoder-agent-sdk';

for await (const message of query({
  prompt: 'Analyze the codebase, find functions without test coverage, and write unit tests for them.',
  options: {
    auth: accessTokenFromEnv(),
    allowedTools: ['Read', 'Write', 'Edit', 'Glob', 'Grep', 'Bash'],
    permissionMode: 'acceptEdits',  // Auto-approve file edits
  },
})) {
  if (message.type === 'assistant') {
    for (const block of message.message.content) {
      if (block.type === 'text') {
        console.log(block.text);              // AI text response
      } else if (block.type === 'tool_use') {
        console.log(`Tool: ${block.name}`);   // Tool being called
      }
    }
  } else if (message.type === 'result') {
    console.log(`Done: ${message.subtype}`);  // Final result
  }
}
```

### 完整最小可用示例（Python）

存为 `agent.py`，`python agent.py` 运行：

```python
import anyio

from qoder_agent_sdk import (
    AssistantMessage,
    QoderAgentOptions,
    ResultMessage,
    TextBlock,
    ToolUseBlock,
    access_token_from_env,
    query,
)

async def main():
    options = QoderAgentOptions(
        auth=access_token_from_env(),
        allowed_tools=["Read", "Write", "Edit", "Glob", "Grep", "Bash"],
        permission_mode="acceptEdits",  # Auto-approve file edits
    )

    async for message in query(
        prompt=(
            "Analyze the codebase, find functions without test coverage, "
            "and write unit tests for them."
        ),
        options=options,
    ):
        if isinstance(message, AssistantMessage):
            for block in message.content:
                if isinstance(block, TextBlock):
                    print(block.text)              # AI text response
                elif isinstance(block, ToolUseBlock):
                    print(f"Tool: {block.name}")   # Tool being called
        elif isinstance(message, ResultMessage):
            print(f"Done: {message.subtype}")      # Final result

anyio.run(main)
```

Agent 会自主浏览项目、定位缺测试的函数、生成测试文件并运行验证。

### 示例里三个选项各自在管什么

| 选项 | 作用 | 注意 |
| --- | --- | --- |
| `auth` | 身份 | `query()` **必传** |
| `allowedTools` / `allowed_tools` | **预授权**（跳过确认） | **不控制可见性** —— 收窄可见面要用 `tools` |
| `permissionMode` / `permission_mode` | 权限基线 | `acceptEdits` 自动接受常见文件编辑 |

上例是"能自动改文件"的配置。要做只读分析，把 `permissionMode` 换成 `dontAsk` 并只给 `['Read', 'Glob', 'Grep']`。详见 [[sdk-permissions]]。

### 单消息 vs 流式输入

`prompt` 传**字符串**时是一次性提交：SDK 完成本轮回复后关闭会话，适合无状态任务。

要在同一会话里连发多条、根据回复决定下一步：

- **TypeScript**：给 `query()` 传**异步消息流**（`AsyncIterable<SDKUserMessage>`）
- **Python**：用 **`QoderSDKClient`** 维护长连接

两者的完整语义见 [[sdk-io-model]]。

### 跑通之后的推荐顺序

1. **实时输出** —— 想要打字机效果就开 `includePartialMessages`，见 [[sdk-io-model]]。
2. **审批与提问** —— 接 `canUseTool` 回调处理工具审批和 `AskUserQuestion`，见 [[sdk-permissions]]。
3. **多轮与恢复** —— 拿到 `session_id` 后用 `resume` 续跑，见 [[sdk-session]]。
4. **自己的工具** —— 用进程内 MCP 把业务能力注册成工具，见 [[sdk-extensions]]。
5. **成本与错误** —— Result 里的 `total_credits` 和 `error_code`，见 [[sdk-model-policy]] 与 [[sdk-errors]]。

### 常见首次失败

| 现象 | 原因 |
| --- | --- |
| `AuthNotConfiguredError` / `auth_not_configured` | 没传 `options.auth` |
| `AuthAccessTokenEnvVarError` | 环境变量不存在（拼错，或只在别的 shell 里 export 过） |
| Result `error_code: 105` | PAT 过期 —— SDK **不会自动刷新 PAT**，需换新 token 重建会话 |
| 进程退出码 41 | 认证失败 |
| Agent 说"没有权限"但没弹审批 | `permissionMode` 是 `dontAsk`，未预授权的工具直接被拒 |

## 交叉引用

- [[sdk-overview]] — SDK 与 qodercli 的进程关系、启动握手做了什么
- [[sdk-io-model]] — 流式输入、增量输出与消息类型全表
- [[sdk-permissions]] — 认证三方式与权限管线完整顺序
- [[sdk-session]] — 会话 ID、恢复与持久化
- [[sdk-api-reference]] — `Options` / `QoderAgentOptions` 全字段速查
- [[sdk-integration-scenarios]] — 选对入口形态（脚本 / 交互工具 / 后端服务）
- [[sdk-errors]] — 错误码与排障决策路径
- [[cli-quickstart]] — CLI 本体的安装与首次使用

## 来源

- raw/qodercli/sdk/quick-start.md [official-docs] 2026-08-15
- raw/qodercli/sdk/authentication.md [official-docs] 2026-08-15
- raw/qodercli/sdk/input-modes.md [official-docs] 2026-08-15
