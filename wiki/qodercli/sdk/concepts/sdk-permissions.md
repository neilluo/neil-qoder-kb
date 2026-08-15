# SDK 权限与认证

> SDK 的安全边界由两层组成：认证（PAT / Service Account / 本机登录态）决定"你是谁"，权限管线（工具可见性 → allow/ask/deny 规则 → 权限回调 → PreToolUse Hooks）决定"能做什么"。

## 概述

认证是 `query()` 的**必传项**（`options.auth`），三种方式对应三类身份。权限则是一条有固定顺序的管线：`tools` 控制模型**能看到**哪些工具，`allowedTools` 只做**预授权**（不控可见性），`disallowedTools` **deny 优先**，剩下的交给 `permissionMode` 和 `canUseTool` 回调，最后由 Hooks 做硬拦截。

最容易出错的两点：把 `allowedTools` 当可见性控制；把 `readOnlyHint` 当权限开关。两者都不是。

## 详细内容

### 认证三方式

| 方式 | 代表身份 | 适用场景 |
| --- | --- | --- |
| PAT（Personal Access Token） | Qoder 用户 | 脚本、CI、宿主应用 |
| Service Account | 组织工作负载 | 后端服务、CI、定时任务 |
| 本机 qodercli 登录态 | 当前登录用户 | 开发者工作站 |

| 能力 | TypeScript | Python |
| --- | --- | --- |
| 环境变量读 PAT | `accessTokenFromEnv()` | `access_token_from_env()` |
| 直接传 PAT | `accessToken()` | `access_token()` |
| Service Account | `serviceAccount()` | `service_account()` |
| 本机登录态 | `qodercliAuth()` | `qodercli_auth()` |

默认环境变量是 `QODER_PERSONAL_ACCESS_TOKEN`，可自定义：`accessTokenFromEnv('MY_QODER_PAT')` / `access_token_from_env("MY_QODER_PAT")`。**`options.env` 优先于进程环境**。

Service Account 两种形态：

```typescript
// 形态一：直接给 key
auth: serviceAccount({ serviceAccountKey })

// 形态二：宿主自己提供并刷新短期令牌（SAT）
auth: serviceAccount({ fetchServiceAccountToken: async () => ({ token, expiresAt }) })
```

Token exchange 端点：

```
POST https://openapi.qoder.sh/api/v1/serviceToken/exchange
{ "grant_type": "client_credentials", "audience": "qoder",
  "scope": "models.read chat.completions", "ttl_seconds": 3600 }
```

返回结构 `ServiceAccountTokenResult`：TS `{ token, expiresAt? }`，Python `ServiceAccountTokenResult(token=..., expires_at=...)`。

**过期处理**：`onAuthExpired` / `on_auth_expired` 回调每个 SDK 会话**最多触发一次**；**SDK 不会自动刷新 PAT**，PAT 过期只能靠宿主换新 token 重建会话。

Python 认证异常：

| 异常类 | `code` |
| --- | --- |
| `AuthNotConfiguredError` | `auth_not_configured` |
| `AuthAccessTokenEnvVarError` | `auth_access_token_env_var_not_configured` |
| `AuthServiceAccountEnvVarError` | `auth_service_account_env_var_not_configured` |

### 权限管线顺序

```
模型看到的工具集合        ← options.tools（不传 = 全部放开）
        ↓
allow / ask / deny 规则   ← disallowedTools（最高优先）> allowedTools > settings.permissions
        ↓
permissionMode 判定       ← default / acceptEdits / plan / auto / dontAsk / bypassPermissions|yolo
        ↓
权限回调                  ← canUseTool 或 permissionPromptToolName（二者互斥）
        ↓
PreToolUse Hooks          ← 最终硬拦截，deny 优先
        ↓
工具执行
```

### `tools` vs `allowedTools`（关键区分）

| 选项 | 语义 | 不传时 |
| --- | --- | --- |
| `tools` | **模型可见工具白名单** | 全部放开（SDK 默认面含持久化 Task 工具） |
| `allowedTools` | **预授权**：跳过权限确认，**不控制可见性** | `[]` |
| `disallowedTools` | 黑名单，**优先级高于** `allowedTools` 与 `permissionMode` | `[]` |

也就是说只写 `allowedTools` 并不能阻止模型看到并尝试调用别的工具；要收窄可见面必须用 `tools`。

### `permissionMode` 7 个枚举

| Mode | 行为 |
| --- | --- |
| `default` | 标准权限行为 |
| `acceptEdits` | 自动接受常见文件编辑类操作 |
| `plan` | 计划模式，默认不执行实际变更 |
| `auto` | 运行时自动判断 allow / deny |
| `dontAsk` | 不交互询问，未预授权操作直接被拒 |
| `bypassPermissions` | 跳过权限检查，**必须显式确认** |
| `yolo` | `bypassPermissions` 的兼容别名 |

`bypassPermissions` / `yolo` 必须同时传 `allowDangerouslySkipPermissions: true` / `allow_dangerously_skip_permissions=True`，否则不生效。运行时切换：`q.setPermissionMode('default')` / `client.set_permission_mode("default")`。

settings 侧可用 `permissions.disableBypassPermissionsMode: 'disable'` 从组织策略层**禁掉跳过模式**。

### 各模式对 `canUseTool` 回调的影响

| 权限模式 | 普通工具 | `AskUserQuestion` |
| --- | --- | --- |
| `default` | 需要确认的调用触发回调 | 调回调让用户回答 |
| `acceptEdits` | 常见文件编辑直接允许；其他仍可能确认 | 调回调 |
| `plan` | 不执行实际修改；必要时仍可请求确认 | 可提问 |
| `auto` | SDK 自动 allow / deny 部分工具，**不保证每次调回调** | 调回调 |
| `dontAsk` | 未提前允许的工具**直接拒绝**，不显示确认 | 问题也被拒绝 |
| `bypassPermissions` / `yolo` | 普通工具直接执行 | **仍然调回调**，SDK 不替用户回答 |

两条硬语义：**`canUseTool` 看不到所有工具调用**（已 allow / 已 deny 的不触发回调），所以不能拿它做完整审计——那要用 Hooks；运行时发出权限请求而 SDK 没配回调时，SDK **fail closed** 报错且工具不执行。

### `canUseTool` 签名与返回

```typescript
type CanUseTool = (
  toolName: string,
  input: Record<string, unknown>,
  options: {
    signal: AbortSignal;
    suggestions?: PermissionUpdate[];
    blockedPath?: string;
    decisionReason?: string;
    title?: string;
    displayName?: string;
    description?: string;
    toolUseID: string;
    agentID?: string;          // 子 Agent 发起时有值
  },
) => Promise<PermissionResult>;
```

```python
CanUseTool = Callable[[str, dict[str, Any], ToolPermissionContext], Awaitable[PermissionResult]]
# 返回 PermissionResultAllow(updated_input=..., updated_permissions=...)
#   或 PermissionResultDeny(message=..., interrupt=...)
```

TS 返回值：`{ behavior: 'allow', updatedInput, updatedPermissions? }` 或 `{ behavior: 'deny', message, interrupt? }`。Python 上下文里的取消信号是 `asyncio.Event | None`（TS 是 `AbortSignal`）；子 Agent ID 在 TS 是 `context.agentID`、Python 是 `context.agent_id`。

`canUseTool` 与 `permissionPromptToolName` **不能同时配置**。

### 拒绝事件消息

```typescript
type SDKPermissionDeniedMessage = {
  type: 'system';
  subtype: 'permission_denied';
  tool_name: string;
  tool_use_id?: string;
  message?: string;
  decision_reason?: string;
  decision_reason_type?: string;
};
```

### 运行时更新权限规则：`PermissionUpdate`

6 种类型：`addRules` / `replaceRules` / `removeRules` / `setMode` / `addDirectories` / `removeDirectories`。`destination` 推荐 `'session'`（只作用于当前会话）。

```typescript
{
  type: 'addRules',
  behavior: 'allow',
  destination: 'session',
  rules: [{ toolName: 'mcp__orders__read_order' }],
}
```

Python 用 `PermissionUpdate(...)` 配 `PermissionRuleValue(tool_name=...)`。

额外可访问目录：`additionalDirectories`（TS）/ `add_dirs`（Python），也可通过 `PermissionUpdate` 的 `addDirectories` 在运行时追加。

### 外部授权工具 `permissionPromptToolName`

把审批交给一个 MCP 工具（适合审批 UI / 工单系统在别的进程里）：

```typescript
type PermissionPromptToolInput = {
  tool_name: string;
  input: Record<string, unknown>;
  tool_use_id?: string;
};

type PermissionPromptToolOutput =
  | { behavior: 'allow'; updatedInput: Record<string, unknown>;
      updatedPermissions?: PermissionUpdate[]; toolUseID?: string }
  | { behavior: 'deny'; message: string; interrupt?: boolean; toolUseID?: string };
```

### settings 里的权限字段

| 字段 | 作用 |
| --- | --- |
| `permissions.allow` | 预授权规则 |
| `permissions.deny` | 拒绝规则（最高优先） |
| `permissions.ask` | 强制询问规则 |
| `permissions.defaultMode` | 默认权限模式 |
| `permissions.disableBypassPermissionsMode` | 设 `'disable'` 时禁用跳过模式 |
| `permissions.additionalDirectories` | 额外可访问目录 |

注意 `settingSources` / `setting_sources` 默认**不加载** user / project / local 磁盘 settings，传 `[]` 显式跳过；不打开就等于沙箱起步。

### 三个权限相关 Hook

| Hook | 时机 | 能力 |
| --- | --- | --- |
| `PreToolUse` | 工具调用前 | 返回 `permissionDecision: 'allow' \| 'deny' \| 'ask' \| 'defer'`，可带 `permissionDecisionReason` 和 `updatedInput` |
| `PermissionRequest` | 进入权限请求时 | 返回 `decision: { behavior: 'deny', message }` 自动批准 / 拒绝 |
| `PermissionDenied` | 拒绝之后 | **只观察**，用于审计告警 |

```typescript
// PreToolUse 硬拦截
return { hookSpecificOutput: {
  hookEventName: 'PreToolUse',
  permissionDecision: 'deny',
  permissionDecisionReason: 'Destructive delete operations are not allowed',
}};
```

多个 hook 冲突时 **deny / block 优先**（最严格生效）。

### MCP Tool Policy

在 MCP server 配置的 `tools: [{ name, permission_policy }]` 里声明，三种取值：`always_allow` / `always_ask` / `always_deny`。这是 server 级的粗粒度策略，与会话级 `allowedTools` / `canUseTool` 叠加生效。

### 生产环境建议的分层

1. **`tools`** 收窄可见工具面（最有效的减面手段）。
2. **`disallowedTools`** 明确禁掉危险工具（deny 优先，不会被别的配置覆盖）。
3. **`permissionMode`** 定基线（后端服务通常 `dontAsk` 或 `acceptEdits` + 严格白名单）。
4. **`canUseTool`** 接自己的审批链路。
5. **`PreToolUse` Hooks** 做正则级硬拦截（危险命令、外部域名请求）。
6. **`PermissionDenied` Hook** 做告警与审计留痕。

不要依赖 `annotations`（`readOnlyHint` 等）做安全控制——CLI 视其为 server 自声明的不可验证提示，**不进入权限管线**。

## 交叉引用

- [[sdk-overview]] — 认证载荷为何不写入消息流（启动握手第 3 步）
- [[sdk-io-model]] — `AskUserQuestion` 走的正是 `canUseTool` 通道
- [[sdk-extensions]] — Hooks 的完整事件表与 MCP server 配置
- [[sdk-errors]] — 认证失败错误码 105 与进程退出码 41
- [[sdk-api-reference]] — `AuthOptions`、`PermissionMode`、`PermissionResult` 完整类型
- [[sdk-integration-scenarios]] — 带人工审批的自动化场景怎么搭
- [[cli-permission-model]] — CLI 本体的权限模型与 settings 规则语法
- [[cli-tool-mcp]] — CLI 侧工具与 MCP 的权限声明

## 来源

- raw/qodercli/sdk/permissions.md [official-docs] 2026-08-15
- raw/qodercli/sdk/authentication.md [official-docs] 2026-08-15
- raw/qodercli/sdk/user-input.md [official-docs] 2026-08-15
- raw/qodercli/sdk/mcp.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md [official-docs] 2026-08-15
