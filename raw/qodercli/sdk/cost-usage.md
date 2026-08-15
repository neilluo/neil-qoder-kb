# 成本和用量

Qoder Agent SDK 会透出 Credits 用量数据。Credits 是 Qoder 的资源用量单位。本文介绍如何查询账号额度、单次模型请求 Credits 和当前会话累计 Credits。

有关 Credits 的产品规则、额度类型和扣减顺序，见 [Credits](/zh/Credits)。

<div id="context-usage" />

## 查看当前上下文用量

使用 `getContextUsage()` / `get_context_usage()` 可以在不启动新一轮 Agent 任务的情况下获取实时上下文快照。SDK 直接向运行中的 CLI 请求该快照，不会在 SDK 内重新计算用量。返回内容包括总体占用率、CLI `/context` 视图中的分类估算、自动压缩状态、重复文件读取、会话统计和可展示的 skills。

<CodeGroup>
  ```typescript TypeScript
  const usage = await q.getContextUsage();

  console.log(`Context used: ${usage.contextWindow.usedPercentage}%`);
  for (const skill of usage.skills.items) {
    console.log(`${skill.name}: ${skill.percentageOfContext}% of context`);
  }

  if (usage.tokenCountsAvailable) {
    console.log(
      `Tokens: ${usage.contextWindow.usedTokens}/${usage.contextWindow.sizeTokens}`,
    );
  }
  ```

  ```python Python
  usage = await client.get_context_usage()

  print(f'Context used: {usage["contextWindow"]["usedPercentage"]}%')
  for skill in usage["skills"]["items"]:
      print(f'{skill["name"]}: {skill["percentageOfContext"]}% of context')

  if usage["tokenCountsAvailable"]:
      window = usage["contextWindow"]
      print(f'Tokens: {window.get("usedTokens")}/{window.get("sizeTokens")}')
  ```
</CodeGroup>

所有百分比字段都采用 `0`–`100` 范围。每个 skill 的 `percentageOfContext` 都以完整 context window 为分母，因此不同于 CLI 的 Skills 页签；该页签中单个 skill 的占比以全部 skills 为分母。

Token 字段为可选字段。当 `tokenCountsAvailable` 为 `false` 时，SDK 会省略这些字段，而不是返回零。各分类值是本地估算，不要求其总和与总体占用率完全一致。

<div id="credits-usage" />

## 查看 Credits 用量

根据需要统计的范围，SDK 提供账号额度、单次模型请求和当前会话累计三种 Credits 用量数据：

| 你要查看的内容     | TypeScript                                 | Python                                      | 数据范围                        |
| ----------- | ------------------------------------------ | ------------------------------------------- | --------------------------- |
| 账号额度和当前会话用量 | `q.getUsageInfo()`                         | `client.get_usage_info()`                   | 账号与当前 CLI 会话的实时快照           |
| 单次模型请求用量    | `message.message.usage`                    | `message.usage`                             | 单个已完成的模型请求                  |
| 当前会话累计用量    | `result.total_credits`、`result.modelUsage` | `result.total_credits`、`result.model_usage` | 当前 CLI 会话从开始到 Result 消息的累计值 |

如果只想在业务代码中查询当前额度，不需要等待一次 Agent 任务结束，使用 `getUsageInfo()` / `get_usage_info()`。如果需要记录每次模型请求或在会话结束时结算，则从消息流读取。

TypeScript 中两处会话统计的命名不同：`getUsageInfo().session` 使用 `total_credits` 和 `model_usage`，Result 消息使用 `total_credits` 和 `modelUsage`。Python 在两处均使用 snake\_case。

<div id="query-credits-usage" />

## 单独查询 Credits 用量

`getUsageInfo()` / `get_usage_info()` 返回账号额度信息，并在可用时通过 `session` 返回当前 CLI 会话累计的 Credits。

<CodeGroup>
  ```typescript TypeScript
  import { accessTokenFromEnv, query } from '@qoder-ai/qoder-agent-sdk';

  let releaseInput: (() => void) | undefined;

  // Keep the CLI session alive without starting an Agent turn.
  async function* noPrompt() {
    await new Promise<void>((resolve) => {
      releaseInput = resolve;
    });
  }

  const q = query({
    prompt: noPrompt(),
    options: {
      auth: accessTokenFromEnv(),
    },
  });

  try {
    await q.initializationResult();

    const usage = await q.getUsageInfo();
    if (usage === null) {
      console.log('Usage is unavailable.');
    } else {
      console.log('Plan:', usage.userType);
      console.log('Overall usage:', usage.totalUsagePercentage);
      console.log('Plan Credits remaining:', usage.userQuota?.remaining);

      if (usage.session) {
        console.log('Session Credits:', usage.session.total_credits);
        for (const [model, modelUsage] of Object.entries(
          usage.session.model_usage,
        )) {
          console.log(model, modelUsage.credits);
        }
      }
    }
  } finally {
    releaseInput?.();
    await q.close();
  }
  ```

  ```python Python
  import anyio

  from qoder_agent_sdk import (
      QoderAgentOptions,
      QoderSDKClient,
      access_token_from_env,
  )

  async def main():
      options = QoderAgentOptions(auth=access_token_from_env())

      async with QoderSDKClient(options=options) as client:
          usage = await client.get_usage_info()
          if usage is None:
              print("Usage is unavailable.")
              return

          print("Plan:", usage.get("userType"))
          print("Overall usage:", usage.get("totalUsagePercentage"))

          user_quota = usage.get("userQuota") or {}
          print("Plan Credits remaining:", user_quota.get("remaining"))

          session = usage.get("session")
          if session is not None:
              print("Session Credits:", session["total_credits"])
              for model, model_usage in session["model_usage"].items():
                  print(model, model_usage["credits"])

  anyio.run(main)
  ```
</CodeGroup>

常用返回字段：

| 字段                      | 说明                                                                              |
| ----------------------- | ------------------------------------------------------------------------------- |
| `userQuota`             | 当前套餐包含的额度，包含 `total`、`used`、`remaining`、`percentage` 和 `unit`                   |
| `addOnQuota`            | 加购额度；账号没有加购额度时可能不存在，`detailUrl` 存在时指向用量明细页                                      |
| `orgResourcePackage`    | 组织共享资源包，使用 `cap` 表示总额度，并提供 `used`、`remaining`、`percentage`、`available` 和 `unit` |
| `totalUsagePercentage`  | 账号所有可用额度的整体用量百分比                                                                |
| `isQuotaExceeded`       | 当前账号的可用额度是否已耗尽                                                                  |
| `session.total_credits` | 当前 CLI 会话累计 Credits                                                             |
| `session.model_usage`   | 当前会话按模型累计的 Credits                                                              |

账号额度与 `session` 是相互独立的数据。账号额度接口暂时不可用时，SDK 仍可能返回只有 `session` 的对象，因此不要通过 `userId` 或 `userQuota` 是否存在来判断会话用量是否可用。

返回 `null` / `None` 表示本次未获取到可用的账号额度或会话 Credits。除未登录、旧版 CLI 不支持外，控制请求失败或服务暂时不可用也可能导致该结果。

完整 API 定义见 [SDK References](/zh/cli/sdk/references)。

<div id="session-credits-usage" />

## 从会话消息读取 Credits

消息流可以同时提供单次请求和会话累计两个统计范围。下面的示例会打印：

- Assistant 消息中的单次模型请求 Credits；
- Result 消息中的当前会话累计 Credits；
- Result 消息中按模型累计的 Credits。

一次 Agent 任务可能触发多次模型请求，因此消息流中可能出现多条带有请求级 Credits 的 Assistant 消息。如果只需要当前会话总量，以 Result 消息的 `total_credits` 为准，不要再与请求级 `credits` 相加。

<CodeGroup>
  ```typescript TypeScript
  import { accessTokenFromEnv, query } from '@qoder-ai/qoder-agent-sdk';

  for await (const message of query({
    prompt: 'Summarize this repository.',
    options: {
      auth: accessTokenFromEnv(),
    },
  })) {
    if (message.type === 'assistant') {
      const usage = message.message.usage;

      if (typeof usage?.credits === 'number') {
        console.log('Request Credits:', usage.credits);
        console.log('Original Credits:', usage.original_credits);
        console.log('Billable:', usage.billable);
      }
    }

    if (message.type === 'result') {
      if (typeof message.total_credits === 'number') {
        console.log('Session Credits:', message.total_credits);
      }

      for (const [model, modelUsage] of Object.entries(message.modelUsage)) {
        if (typeof modelUsage.credits === 'number') {
          console.log(model, modelUsage.credits);
        }
      }
    }
  }
  ```

  ```python Python
  import anyio

  from qoder_agent_sdk import (
      AssistantMessage,
      QoderAgentOptions,
      ResultMessage,
      access_token_from_env,
      query,
  )

  async def main():
      options = QoderAgentOptions(auth=access_token_from_env())

      async for message in query(
          prompt="Summarize this repository.",
          options=options,
      ):
          if isinstance(message, AssistantMessage) and message.usage is not None:
              credits = message.usage.get("credits")
              if credits is not None:
                  print("Request Credits:", credits)
                  print("Original Credits:", message.usage.get("original_credits"))
                  print("Billable:", message.usage.get("billable"))

          if isinstance(message, ResultMessage):
              if message.total_credits is not None:
                  print("Session Credits:", message.total_credits)

              for model, model_usage in (message.model_usage or {}).items():
                  credits = model_usage.get("credits")
                  if credits is not None:
                      print(model, credits)

  anyio.run(main)
  ```
</CodeGroup>

<div id="credits-fields" />

## 字段含义

| 字段                                     | 统计范围   | 说明                         |
| -------------------------------------- | ------ | -------------------------- |
| `credits`                              | 单次模型请求 | 优惠或折扣生效后的 Credits          |
| `original_credits`                     | 单次模型请求 | 优惠或折扣生效前的 Credits；没有该数据时省略 |
| `billable`                             | 单次模型请求 | 该请求是否计入用户的 Credits 用量      |
| `total_credits`                        | 当前会话累计 | 从当前 CLI 会话开始累计的 Credits    |
| TypeScript `modelUsage[model].credits` | 当前会话累计 | 指定模型在当前会话累计的 Credits       |
| Python `model_usage[model]["credits"]` | 当前会话累计 | 指定模型在当前会话累计的 Credits       |

> **注意**：不要从 Result 消息的 `usage` 字段读取请求级 Credits。`credits`、`original_credits` 和 `billable` 应从 Assistant 消息读取，会话累计 Credits 应从 `total_credits` 或按模型统计字段读取。

<div id="compatibility" />

## 兼容性说明

- Credits 相关字段为可选字段，以兼容旧版 CLI。读取前应判断字段是否存在，不要把缺失值当作 `0`。
- `total_credits` 是会话累计值。不要把多条 Result 消息中的该字段再次相加，否则可能重复计算。
- 请求级 `credits` 与 Result 中的会话累计 Credits 是同一批消耗的不同统计范围，不要把二者相加。
- 如果需要展示账号剩余额度，以 `getUsageInfo()` / `get_usage_info()` 返回的额度桶为准，不要通过累加会话消息自行推算。

<div id="next-steps" />

## 下一步

- [Credits](/zh/Credits) — Credits 类型、扣减顺序和用量查看方式
- [SDK References](/zh/cli/sdk/references) — 完整消息与控制 API
