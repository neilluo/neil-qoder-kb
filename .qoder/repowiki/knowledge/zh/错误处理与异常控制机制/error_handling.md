该知识库系统（Qoder KB）主要记录了 Qoder 系列产品（Cloud Agents, CLI, Desktop, Wake, Work）的架构与使用规范。在**错误处理**方面，代码库本身（Python/Shell 脚本）采用了基础的异常捕获与退出码控制，而其所描述的 Qoder 产品体系则建立了一套完善的、基于 HTTP 状态码、SSE 事件流和权限决策的错误反馈与恢复机制。

### 1. 核心错误处理模式

#### A. HTTP API 错误语义 (Cloud Agents)
Qoder Cloud Agents 采用标准的 RESTful 错误响应模式，通过 HTTP 状态码和错误类型标识问题：
*   **400 `invalid_request_error`**: 请求格式错误或必填字段缺失（如更新 Agent 时缺少 `version`）。
*   **401/403**: 认证失败或权限不足（PAT 无效或范围受限）。
*   **409 `conflict_error`**: 资源冲突。典型场景包括：
    *   **乐观并发控制 (OCC)**: 更新 Agent 时提供的 `version` 与服务器不一致。
    *   **状态冲突**: 向处于 `processing` 状态的 Session 发送新消息。
*   **恢复策略**: 对于 409 冲突，官方建议采用“获取最新状态 -> 合并变更 -> 重试”的模式。

#### B. SSE 事件流错误通知 (Real-time)
在长连接会话中，错误通过 Server-Sent Events (SSE) 异步推送：
*   **`session.error`**: 运行时发生未预期异常时触发。
*   **`stop_reason.type = "error"`**: 在 `session.status_idle` 事件中，通过 `stop_reason` 字段标识会话因错误而终止。
*   **断线重连**: 客户端需监听连接状态，若 30 秒无心跳或收到 `terminated` 事件，应利用 `after_id` 参数进行增量重连。

#### C. 权限与工具执行错误 (CLI & Hooks)
Qoder CLI 通过权限系统和钩子（Hooks）实现前置错误拦截与后置失败处理：
*   **权限决策**: 工具调用前经过 `allow/ask/deny` 决策链。若被拒绝，触发 `PermissionDenied` 事件。
*   **Hook 错误处理**:
    *   `PostToolUseFailure`: 工具执行失败后触发，允许注入自定义恢复逻辑或通知。
    *   `StopFailure`: 轮次因 API 错误（如 `rate_limit`, `authentication_failed`）终止时触发。
*   **退出码规范**: 在 Command Hook 中，退出码 `1` 表示需用户确认，`2` 表示阻止执行或唤醒主进程。

### 2. 关键文件与组件

*   **`raw/cloud-agents/events-stream.md`**: 定义了 `session.error` 事件及 `stop_reason` 中的错误类型。
*   **`wiki/cloud-agents/guides/troubleshooting.md`**: 汇总了常见的 HTTP 错误码（400, 401, 409）及其排查解决方案。
*   **`raw/qodercli/hooks.md`**: 详细描述了 `PostToolUseFailure` 和 `StopFailure` 等错误相关钩子事件。
*   **`scripts/regression.py`**: 展示了基础脚本层面的错误处理，使用 `try-except` 捕获 `ImportError` 并提供 YAML 解析的回退方案。
*   **`scripts/ingest.sh`**: 使用 `set -euo pipefail` 确保脚本在遇到错误命令或未定义变量时立即终止，防止错误扩散。

### 3. 开发者约定与建议

*   **API 集成**: 必须处理 409 冲突，实现自动重试逻辑；在 SSE 连接中必须处理 `session.error` 事件并实现断线重连。
*   **CLI 扩展**: 编写 Hook 时应利用 `PostToolUseFailure` 记录失败上下文；通过退出码明确表达拦截意图。
*   **脚本健壮性**: 维护脚本应遵循“快速失败”原则，并在关键依赖缺失时提供友好的降级提示。