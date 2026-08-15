# 错误处理与错误码

Qoder Agent SDK 分别报告任务失败、SDK 失败和进程退出。处理错误时应优先使用最具体的信号，而不是把所有非成功状态都当作异常。

```text
哪里失败了？
   |
   +-- Agent 已结束任务，但任务未成功
   |      `result` 消息：subtype、errors、可选 error_code
   |
   +-- SDK 无法启动或维持会话
   |      抛出的异常：异常类型、code 和诊断字段
   |
   `-- qodercli 进程停止
          进程退出码：Transport 层诊断信息
```

Result 消息中的数值 `error_code` 和 qodercli 进程退出码属于两套不同的编号体系，不要用其中一套的数值匹配另一套。

<div id="推荐处理顺序" />

## 推荐处理顺序

1. 持续消费消息，直到 SDK 产出 `result` 或抛出异常。
2. 收到 Result 后，先检查 `subtype` 和 `is_error`；只有在 `error_code` 存在时，才用它选择更具体的恢复策略。
3. 在整个消息迭代外捕获 SDK 异常，根据异常类型和字段诊断配置、运行时或 Transport 问题。
4. 记录会话 ID、Result subtype、错误码和异常名称。默认不要记录认证信息或完整源码内容。

一个失败会话可能先产出失败 Result，随后又因为进程非正常退出而抛出异常。可以同时记录两者用于诊断，但不要针对同一次失败向用户显示两次通知。

<div id="result-subtype" />

## Result subtype

| `subtype`                | 含义                        | 建议处理方式                                        |
| ------------------------ | ------------------------- | --------------------------------------------- |
| `success`                | Agent 已完成当前任务             | 读取 `result`，继续会话或关闭会话                         |
| `error_during_execution` | 因执行、模型、服务、认证或不可恢复的工具错误而停止 | 读取 `errors`；存在 `error_code` 时据此处理；只有瞬时故障才适合重试 |
| `error_max_turns`        | Agent 达到配置的最大轮数           | 先检查循环或被阻止的工具，确认确实需要更多轮次后再提高限制                 |

未来的运行时可能增加新的 Result subtype。应用应保留兜底分支，记录未知 subtype 和 `errors`，不要假设上表覆盖所有值。

<div id="处理-result" />

## 处理 Result

两种 SDK 的 Result 对象都提供可选的数值 `error_code`：TypeScript 对应 `SDKResultMessage`，Python 对应 `ResultMessage`。字段存在时可以据此处理，但不要通过解析面向用户的错误文本提取错误码。

<CodeGroup>
  ```typescript TypeScript
  import {
    QoderCliProcessError,
    accessTokenFromEnv,
    query,
  } from '@qoder-ai/qoder-agent-sdk';

  let resultReceived = false;

  try {
    for await (const message of query({
      prompt: '运行测试套件，并解释所有失败项。',
      options: { auth: accessTokenFromEnv() },
    })) {
      if (message.type !== 'result') continue;

      resultReceived = true;
      if (message.subtype === 'success' && !message.is_error) {
        console.log(message.result);
        continue;
      }

      console.error({
        subtype: message.subtype,
        errorCode: message.error_code,
        errors: message.errors,
        sessionId: message.session_id,
      });

      if (message.error_code === 105) {
        // 获取新凭据，并创建新的 SDK 会话。
      } else if ([500, 10408, 10500].includes(message.error_code ?? -1)) {
        // 稍后使用有次数上限的指数退避重试。
      }
    }
  } catch (error) {
    if (error instanceof QoderCliProcessError) {
      console.error({
        exitCode: error.exitCode,
        signal: error.signal,
        stderr: error.stderr,
        resultReceived,
      });
    } else {
      throw error;
    }
  }
  ```

  ```python Python
  import anyio

  from qoder_agent_sdk import (
      ProcessError,
      QoderAgentOptions,
      QoderSDKError,
      ResultMessage,
      access_token_from_env,
      query,
  )

  async def main() -> None:
      options = QoderAgentOptions(auth=access_token_from_env())
      result_received = False

      try:
          async for message in query(
              prompt="运行测试套件，并解释所有失败项。",
              options=options,
          ):
              if not isinstance(message, ResultMessage):
                  continue

              result_received = True
              if message.subtype == "success" and not message.is_error:
                  print(message.result)
                  continue

              print(
                  {
                      "subtype": message.subtype,
                      "error_code": message.error_code,
                      "errors": message.errors,
                      "session_id": message.session_id,
                  }
              )

              if message.error_code == 105:
                  # 获取新凭据，并创建新的 SDK 会话。
                  pass
              elif message.error_code in (500, 10408, 10500):
                  # 稍后使用有次数上限的指数退避重试。
                  pass
      except ProcessError as error:
          print(
              {
                  "exit_code": error.exit_code,
                  "stderr": error.stderr,
                  "result_received": result_received,
              }
          )
      except QoderSDKError as error:
          print({"sdk_error": type(error).__name__, "code": getattr(error, "code", None)})
          raise

  anyio.run(main)
  ```
</CodeGroup>

<div id="result-错误码" />

## Result 错误码

当前 qodercli 会把下列数值码归一化，并可能通过两种 SDK 的 `message.error_code` 返回。该字段是可选字段；qodercli 也可能透传下表未列出的数值服务错误码。因此应保留未知值用于日志，并使用 `subtype` 和 `errors` 作为兜底。

### 认证与配额

| 错误码   | 含义                           | 建议处理方式                |
| ----: | ---------------------------- | --------------------- |
| `105` | 登录态或 Access Token 已过期        | 获取有效凭据并创建新会话；注册认证过期回调 |
| `110` | 达到当日用量限制                     | 等待用量周期重置，或检查账户限制      |
| `113` | 用量配额耗尽                       | 检查配额和套餐状态，不要立即原样重试    |
| `114` | 达到免费试用账户限制                   | 检查账户资格或升级选项           |
| `115` | 达到免费用户配额                     | 等待配额恢复或检查升级选项         |
| `116` | 团队管理员 Credits 耗尽             | 由团队管理员补充或调整 Credits   |
| `117` | 团队成员 Credits 耗尽              | 请团队管理员分配或补充 Credits   |
| `118` | 个人 Credits 耗尽                | 补充 Credits，或使用仍有额度的账户 |
| `119` | 所选模型的免费额度已用完                 | 选择可用模型、等待额度恢复或检查套餐    |
| `122` | Billing Group 的 Credits 达到上限 | 请账单管理员检查 Group 限制     |

### 请求与策略

| 错误码     | 含义               | 建议处理方式                        |
| ------: | ---------------- | ----------------------------- |
| `406`   | 因敏感内容或模型拒绝而阻止请求  | 修改任务或输入内容，不要原样重试              |
| `416`   | 请求的范围或结构无法满足     | 查看 `errors`，缩小或修正请求范围         |
| `430`   | 不支持请求的能力         | 升级到兼容的 SDK/qodercli，或改用受支持的能力 |
| `47902` | 达到 Agent 最大轮数    | 提高轮数前先检查循环、权限和工具失败            |
| `48716` | Hook 阻止 Agent 执行 | 检查对应 Hook 的决策，并修改 Hook 或任务    |
| `80411` | 输入内容过长           | 减少任务文本、附件或保留的上下文              |
| `80412` | 图片或文档数量过多        | 减少媒体附件数量后重试                   |

### 服务与模型运行时

| 错误码      | 含义            | 建议处理方式                                    |
| -------: | ------------- | ----------------------------------------- |
| `500`    | 请求或网络失败       | 检查网络连接，使用有次数上限的指数退避重试                     |
| `10408`  | 请求超时          | 使用退避策略重试；反复超时时缩小任务范围                      |
| `10500`  | 模型服务内部错误      | 稍后重试；联系支持时保留会话 ID                         |
| `10605`  | 模型请求正在排队      | qodercli 通常会等待并重试；如果最终 Result 仍返回此码，应稍后重试 |
| `100400` | 自定义模型服务错误     | 检查自定义 Provider Endpoint 和服务状态             |
| `100401` | 自定义模型认证失败     | 刷新或修正自定义 Provider 凭据                      |
| `100403` | 自定义模型不可用或无权访问 | 检查模型权限与 Provider 配置，或选择其他模型               |

<Warning>只重试已确认属于瞬时故障的错误，并设置最大尝试次数、指数退避和随机抖动。认证、配额、策略、输入和配置错误必须先改变条件，再尝试运行。</Warning>

<div id="sdk-异常" />

## SDK 异常

SDK 异常表示应用无法配置、启动、控制或继续会话，与 Agent 返回失败 Result 是两种不同情况。

| 场景                      | TypeScript                              | Python                                    | 关键字段                                                  |
| ----------------------- | --------------------------------------- | ----------------------------------------- | ----------------------------------------------------- |
| 未配置认证                   | 带 `code: "auth_not_configured"` 的 Error | 带 `code: "auth_not_configured"` 的 Error   | `code`                                                |
| PAT 环境变量不存在             | `AuthAccessTokenEnvVarError`            | `AuthAccessTokenEnvVarError`              | `code`                                                |
| Service Account 环境变量不存在 | `AuthServiceAccountEnvVarError`         | `AuthServiceAccountEnvVarError`           | `code`                                                |
| 找不到或无法启动 qodercli       | `QoderCliProcessError`                  | `CLINotFoundError` / `CLIConnectionError` | 错误消息；TypeScript `stderr`；Python 路径/消息                 |
| qodercli 意外退出           | `QoderCliProcessError`                  | `ProcessError`                            | `exitCode` / `exit_code`、`stderr`；TypeScript `signal` |
| 模型选择回调超时                | `ModelPolicyTimeoutError`               | `ModelPolicyTimeoutError`                 | `timeoutMs` / `timeout_ms`                            |
| 协议版本不兼容                 | `ProtocolVersionMismatchError`          | `ProtocolVersionMismatchError`            | CLI 和 SDK 的协议版本                                       |
| 运行时缺少所需能力               | `UnsupportedCliCapabilityError`         | `UnsupportedCliCapabilityError`           | `capability`                                          |

两种 SDK 共用的机器可读认证配置错误码如下：

| `code`                                        | 含义                          |
| --------------------------------------------- | --------------------------- |
| `auth_not_configured`                         | 没有提供认证方式                    |
| `auth_access_token_env_var_not_configured`    | 配置的 PAT 环境变量不存在             |
| `auth_service_account_env_var_not_configured` | 配置的 Service Account 环境变量不存在 |

对于启动后发现的凭据过期，请使用 `onAuthExpired` / `on_auth_expired`，并用有效凭据创建新会话。详见 [SDK 认证](/zh/cli/sdk/authentication)。

<div id="qodercli-进程退出码" />

## qodercli 进程退出码

使用 SDK 的应用通常应处理 Result 和 SDK 异常，不应直接根据进程退出码编排业务逻辑。退出码主要用于 Transport 诊断，或直接启动 qodercli 的场景。

| 退出码   | 含义                          |
| ----: | --------------------------- |
| `0`   | 进程正常退出                      |
| `1`   | 通用或未分类失败                    |
| `41`  | 认证失败；配置了认证过期回调时，SDK 也会触发该回调 |
| `42`  | 输入或命令行参数无效                  |
| `44`  | 致命沙箱错误                      |
| `52`  | 致命配置错误                      |
| `53`  | 致命轮数限制错误                    |
| `54`  | 致命工具执行错误                    |
| `130` | 取消或中断                       |

其他退出码或终止信号可能来自操作系统、自定义运行时或子进程。TypeScript 通过 `QoderCliProcessError.exitCode` 和 `.signal` 暴露；Python 通过 `ProcessError.exit_code` 暴露可用的退出码。

<div id="日志与问题反馈" />

## 日志与问题反馈

一条可用于排障的失败记录应包含：

- SDK 语言和版本
- `system/init` 消息中的 qodercli 版本（如果可用）
- `session_id`、Result `subtype`、可选 `error_code` 和 `errors`
- 异常类型、机器可读 `code`、进程退出码和信号
- 失败发生在初始化前、工具调用期间，还是 Result 产生后

除非经过批准的排障流程明确需要，否则应隐去 PAT、Service Account Key、Authorization Header、完整任务文本、源码和工具输出。

<div id="下一步" />

## 下一步

- [SDK 认证](/zh/cli/sdk/authentication) — 配置凭据并处理过期
- [权限控制](/zh/cli/sdk/permissions) — 了解工具拒绝和审批行为
- [Hooks](/zh/cli/sdk/hooks) — 排查 Hook 阻止执行的问题
- [会话控制](/zh/cli/sdk/session-control) — 中断和管理运行中的会话
- [SDK References](/zh/cli/sdk/references) — 查看 TypeScript 和 Python 的准确类型
