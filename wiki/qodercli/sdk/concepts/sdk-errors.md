# SDK 错误处理与错误码

> SDK 的错误分三套互不相通的体系：Result 消息（`subtype` + 数值 `error_code`）、SDK 异常类、qodercli 进程退出码；**Result 的 `error_code` 与进程退出码是两套完全不同的编号**。

## 概述

排障第一步是确认错误来自哪一层：**Result 消息**表示会话跑起来了但任务没成功（模型拒绝、配额耗尽、Hook 拦截）；**SDK 异常**表示 SDK 自身或握手阶段就出了问题（认证未配、找不到 CLI、协议不兼容）；**进程退出码**表示 qodercli 子进程非正常终止。

三者不要互相套用编号 —— 例如"认证失败"在 Result 里是 `105`，在进程退出码里是 `41`。

## 详细内容

### 第一层：Result 消息

`subtype` 三个取值：

| subtype | 含义 |
| --- | --- |
| `success` | 任务正常完成 |
| `error_during_execution` | 执行过程中出错 |
| `error_max_turns` | 达到 `maxTurns` 上限 |

出错时 Result 还带 `errors` 和可选的数值 `error_code`。

#### 认证与配额错误码

| 码 | 含义 |
| --- | --- |
| 105 | 登录态 / Access Token 过期 |
| 110 | 当日用量限制 |
| 113 | 配额耗尽 |
| 114 | 免费试用账户限制 |
| 115 | 免费用户配额 |
| 116 | 团队管理员 Credits 耗尽 |
| 117 | 团队成员 Credits 耗尽 |
| 118 | 个人 Credits 耗尽 |
| 119 | 所选模型免费额度用完 |
| 122 | Billing Group Credits 上限 |

#### 请求与策略错误码

| 码 | 含义 |
| --- | --- |
| 406 | 敏感内容 / 模型拒绝 |
| 416 | 范围或结构无法满足 |
| 430 | 不支持的能力 |
| 47902 | 达到 Agent 最大轮数 |
| 48716 | **Hook 阻止执行** |
| 80411 | 输入内容过长 |
| 80412 | 图片或文档数量过多 |

#### 服务与模型运行时错误码

| 码 | 含义 |
| --- | --- |
| 500 | 请求 / 网络失败 |
| 10408 | 请求超时 |
| 10500 | 模型服务内部错误 |
| 10605 | 模型请求正在排队 |
| 100400 | 自定义模型服务错误 |
| 100401 | 自定义模型认证失败 |
| 100403 | 自定义模型不可用或无权访问 |

### 第二层：SDK 异常类

| 场景 | TypeScript | Python | 关键字段 |
| --- | --- | --- | --- |
| 未配置认证 | `Error`（`code: 'auth_not_configured'`） | `AuthNotConfiguredError` | `code` |
| PAT 环境变量不存在 | `AuthAccessTokenEnvVarError` | `AuthAccessTokenEnvVarError` | `code` |
| Service Account 环境变量不存在 | `AuthServiceAccountEnvVarError` | `AuthServiceAccountEnvVarError` | `code` |
| 找不到 / 无法启动 qodercli | `QoderCliProcessError` | `CLINotFoundError` / `CLIConnectionError` | 消息、`stderr` |
| qodercli 意外退出 | `QoderCliProcessError` | `ProcessError` | `exitCode` / `exit_code`、`stderr`、TS 还有 `signal` |
| 模型选择回调超时 | `ModelPolicyTimeoutError` | `ModelPolicyTimeoutError` | `timeoutMs` / `timeout_ms` |
| 协议版本不兼容 | `ProtocolVersionMismatchError` | `ProtocolVersionMismatchError` | 协议版本 |
| 运行时缺少能力 | `UnsupportedCliCapabilityError` | `UnsupportedCliCapabilityError` | `capability` |
| **Cloud runtime 用了非 PAT 鉴权** | `Error`（`code: 'cloud_agent_auth_requires_access_token'`） | `CloudAgentUnsupportedAuthError` | `code` |
| **Cloud OpenAPI 非 2xx / SSE 异常** | `Error`（`code: 'cloud_agent_api_error'`） | `CloudAgentApiError` | `status`、`message` |

Python 侧顶层异常基类是 **`QoderSDKError`** —— 兜底 `except QoderSDKError` 即可捕获全部 SDK 异常。

认证异常的 `code` 取值：`auth_not_configured`、`auth_access_token_env_var_not_configured`、`auth_service_account_env_var_not_configured`。

两个 Cloud 异常只在 Cloud Agent runtime 下出现；那种模式下**没有本地子进程，因此第三层进程退出码整体不适用**，而传错选项（`hooks` / `mcpServers` / 权限模式等）也不走这两个错误类，而是**同步抛参数错误**。具体能力边界见 [[sdk-cloud-agent]]。

### 第三层：qodercli 进程退出码

| 退出码 | 含义 |
| --- | --- |
| 0 | 正常 |
| 1 | 通用失败 |
| 41 | **认证失败**（同时触发认证过期回调） |
| 42 | 输入或命令行参数无效 |
| 44 | 致命沙箱错误 |
| 52 | 致命配置错误 |
| 53 | 致命轮数限制错误 |
| 54 | 致命工具执行错误 |
| 130 | 取消或中断 |

### 不通过异常上报的三类失败（容易漏掉）

| 情况 | 表现 | 处理 |
| --- | --- | --- |
| 外置会话存储写入失败 | `system/mirror_error`（TS）/ `SDKMirrorErrorMessage`（Python），**对话不中断** | 必须显式监听该消息，否则历史静默丢失 |
| 权限被拒 | `SDKPermissionDeniedMessage`（`type: 'system'`, `subtype: 'permission_denied'`） | 读 `tool_name` / `decision_reason` 做告警 |
| plugin 加载失败 | 不存在的 `--plugin-dir` 被**静默忽略**，损坏的资源不进 init 响应 | 只能靠 `reloadPlugins()` 返回的 `error_count` 兜底诊断 |

### 排障决策路径

1. **拿到异常还是 Result？** 异常 → 第二层表；Result → 看 `subtype` 与 `error_code`。
2. **异常里有 `exitCode` / `exit_code`？** 有 → 对第三层退出码表（41 认证、42 参数、44 沙箱、52 配置、53 轮数、54 工具、130 中断），并读 `stderr`。
3. **`error_code` 在 1xx 区间？** 认证或配额问题 → 换 token、查 `getUsageInfo().isQuotaExceeded`、检查 Credits 归属（个人 118 / 团队成员 117 / 团队管理员 116）。
4. **`error_code` = 48716？** 自己的 Hook 拦掉了 —— 查 `PreToolUse` / `PermissionRequest` 回调的 deny 分支和 `permissionDecisionReason`。
5. **`error_code` = 47902 或 subtype = `error_max_turns`？** 提高 `maxTurns` 或收窄任务范围。
6. **`error_code` = 10605？** 模型请求排队中，属可重试瞬时状态。
7. **`ModelPolicyTimeoutError`？** 动态模型回调超时 —— 动态模式**没有自动降级**，必须在回调里 try/catch 并始终返回非空 model；或调大 `resolveModelTimeoutMs`（默认 500ms）。
8. **`ProtocolVersionMismatchError` / `UnsupportedCliCapabilityError`？** SDK 与 qodercli 版本不匹配 —— 让 CLI 由 SDK 自带，不要混用手动安装的 CLI；后者的 `capability` 字段直接指明缺失能力。
9. **什么都没报但结果不对？** 检查是否被 `tools` 收窄了可见工具面，或被 `--disable-builtin-skills` 拿掉了内置 skill（见 [[sdk-extensions]]）。

### 稳健处理模板

```typescript
try {
  for await (const msg of q) {
    if (msg.type === 'system' && msg.subtype === 'mirror_error') {
      logger.error('session mirror failed', msg);          // 不中断，但必须记录
    } else if (msg.type === 'system' && msg.subtype === 'permission_denied') {
      logger.warn('tool denied', msg.tool_name, msg.decision_reason);
    } else if (msg.type === 'result') {
      if (msg.subtype !== 'success') {
        logger.error('task failed', msg.subtype, (msg as any).error_code, msg.errors);
      }
    }
  }
} catch (e) {
  // 第二层：SDK 异常。有 exitCode 的对进程退出码表
  logger.error('sdk error', e);
}
```

```python
from qoder_agent_sdk import QoderSDKError

try:
    async for msg in query(prompt=..., options=options):
        if isinstance(msg, ResultMessage) and msg.subtype != "success":
            logging.error("task failed: %s %s", msg.subtype, getattr(msg, "error_code", None))
except QoderSDKError as e:
    logging.error("sdk error: %s", e)
```

## 交叉引用

- [[sdk-overview]] — 协议版本与能力协商在启动握手中的位置
- [[sdk-permissions]] — 认证异常的 `code` 与权限拒绝事件的完整结构
- [[sdk-model-policy]] — 配额 / Credits 错误码对应的用量查询方式
- [[sdk-session]] — `mirror_error` 与外置存储的尽力而为语义
- [[sdk-extensions]] — Hook 拦截（48716）与 plugin 加载失败的诊断
- [[sdk-io-model]] — Result 消息在消息流中的位置与分流方式
- [[sdk-api-reference]] — 异常类与 Result 消息的完整类型定义
- [[sdk-cloud-agent]] — Cloud runtime 的鉴权要求、SSE 异常合成 result 与不支持选项清单

## 来源

- raw/qodercli/sdk/errors.md [official-docs] 2026-08-15
- raw/qodercli/sdk/authentication.md [official-docs] 2026-08-15
- raw/qodercli/sdk/session-storage.md [official-docs] 2026-08-15
- raw/qodercli/sdk/plugins.md [official-docs] 2026-08-15
- raw/qodercli/sdk/model-policy.md [official-docs] 2026-08-15
- raw/qodercli/sdk/cloud-agent.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-python.md [official-docs] 2026-08-15
