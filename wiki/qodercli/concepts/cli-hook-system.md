# CLI Hook System — 钩子系统

> Agent 执行生命周期的可编程拦截机制。官方参考页列 27 个事件、4 种 Handler；官方使用指南的总览表只列 23 个；本地 1.0.16 实测识别 30 个事件、5 种 Handler。本页并列三份清单。

## 概述

Hooks 通过 JSON 配置在 Qoder CLI 生命周期的事件点注入自定义逻辑。

```text
事件(Event) × 匹配器(Matcher) × 处理器(Handler) = Hook
```

**事件数量存在三份互不一致的清单**，这是使用 Hooks 时最容易踩的坑：

| 来源 | 事件数 | 证据等级 |
| --- | --- | --- |
| `raw/qodercli/hooks-reference.md`（官方参考页） | **27** | [official-docs] |
| `raw/qodercli/hooks.md`「事件清单 → 总览」表（官方使用指南） | **23** | [official-docs] |
| `qoder 1.0.16` 本地实测 | **30** | [verified-by-api] |

官方两页自身就差 4 个事件（参考页多出 `TaskCreated` `TaskCompleted` `TeammateIdle` `Setup`）。实测比参考页多出 3 个（`UserPromptExpansion` `PostToolBatch` `MessageDisplay`），这 3 个在**当前 raw 全集中零匹配**。

写配置时以**参考页的 27 个**为准最稳妥；需要用到实测独有的 3 个事件时，把它们视为未文档化能力，并做好未来版本失效的准备。

## 详细内容

### 事件清单三方对账

图例：`✔` 收录 / `—` 未收录。

#### 会话级

| 事件 | 参考页(27) | 指南(23) | 实测(30) | 触发时机 |
| --- | --- | --- | --- | --- |
| `SessionStart` | ✔ | ✔ | ✔ | 会话开始或恢复 |
| `SessionEnd` | ✔ | ✔ | ✔ | 会话终止 |
| `Setup` | ✔ | — | ✔ | `--init-only` 或 `--maintenance` 启动 |

#### 轮次级

| 事件 | 参考页 | 指南 | 实测 | 触发时机 |
| --- | --- | --- | --- | --- |
| `UserPromptSubmit` | ✔ | ✔ | ✔ | 用户提交 prompt 后 |
| `Stop` | ✔ | ✔ | ✔ | Agent 完成响应 |
| `StopFailure` | ✔ | ✔ | ✔ | 轮次因 API 错误终止 |
| `TeammateIdle` | ✔ | — | ✔ | Agent Team 成员即将空闲，见 [[cli-agent-team]] |
| `UserPromptExpansion` | — | — | ✔ [disputed] | 命令展开为 prompt 时 |

#### 工具级

| 事件 | 参考页 | 指南 | 实测 | 触发时机 / 决策能力 |
| --- | --- | --- | --- | --- |
| `PreToolUse` | ✔ | ✔ | ✔ | 工具调用前，**可阻止**；可返回 `permissionDecision: allow\|deny\|ask` 直接覆盖权限管道结果 |
| `PostToolUse` | ✔ | ✔ | ✔ | 工具调用成功后 |
| `PostToolUseFailure` | ✔ | ✔ | ✔ | 工具调用失败后 |
| `PermissionRequest` | ✔ | ✔ | ✔ | 权限管道产出 `ask` 后、弹窗前；可返回 `decision.behavior` 为 `allow`/`deny` 代替用户交互 |
| `PermissionDenied` | ✔ | ✔ | ✔ | `auto` 模式拒绝工具调用后，可 retry |
| `PostToolBatch` | — | — | ✔ [disputed] | 并行工具调用全部完成后 |

`PreToolUse` 与 `PermissionRequest` 是权限系统唯一的两个可编程注入点，优先级高于权限模式，详见 [[cli-permission-model]]。

#### 子代理 / 任务级

| 事件 | 参考页 | 指南 | 实测 | 触发时机 |
| --- | --- | --- | --- | --- |
| `SubagentStart` | ✔ | ✔ | ✔ | 子代理启动 |
| `SubagentStop` | ✔ | ✔ | ✔ | 子代理完成 |
| `TaskCreated` | ✔ | — | ✔ | 任务创建 |
| `TaskCompleted` | ✔ | — | ✔ | 任务完成 |

#### 上下文 / 配置级

| 事件 | 参考页 | 指南 | 实测 | 触发时机 |
| --- | --- | --- | --- | --- |
| `PreCompact` | ✔ | ✔ | ✔ | 上下文压缩前 |
| `PostCompact` | ✔ | ✔ | ✔ | 上下文压缩后 |
| `InstructionsLoaded` | ✔ | ✔ | ✔ | `AGENTS.md` / rules 加载时 |
| `ConfigChange` | ✔ | ✔ | ✔ | 配置文件变化 |

#### 文件 / 环境 / 工作树

| 事件 | 参考页 | 指南 | 实测 | 触发时机 |
| --- | --- | --- | --- | --- |
| `FileChanged` | ✔ | ✔ | ✔ | 被监听文件磁盘变化 |
| `CwdChanged` | ✔ | ✔ | ✔ | 工作目录变化 |
| `WorktreeCreate` | ✔ | ✔ | ✔ | 工作树创建，**可返回自定义 worktree 路径** |
| `WorktreeRemove` | ✔ | ✔ | ✔ | 工作树移除（清理） |

Worktree 相关事件同时作用于会话内创建的 worktree 和启用 `isolation: worktree` 的 Subagent，见 [[cli-parallel-execution]]。

#### MCP / 展示 / 通知

| 事件 | 参考页 | 指南 | 实测 | 触发时机 |
| --- | --- | --- | --- | --- |
| `Elicitation` | ✔ | ✔ | ✔ | MCP 服务器请求用户输入 |
| `ElicitationResult` | ✔ | ✔ | ✔ | 用户响应 MCP elicitation |
| `Notification` | ✔ | ✔ | ✔ | 通知发送时 |
| `MessageDisplay` | — | — | ✔ [disputed] | 助手消息流式显示时 |

### Handler 类型：官方 4 种 vs 实测 5 种 [disputed]

| 类型 | 参考页 | 实测 | 通信方式 |
| --- | --- | --- | --- |
| `command` | ✔ | ✔ | stdin JSON → stdout JSON + 退出码 |
| `http` | ✔ | ✔ | 请求体 JSON → 响应体 JSON |
| `prompt` | ✔ | ✔ | 独立会话中单轮 LLM 判断，返回 `{ok, reason}` |
| `agent` | ✔ | ✔ | 子代理调工具检查后必须调 `StructuredOutput` 返回 `{ok, reason}` |
| `mcp_tool` | — | ✔ [disputed] | MCP 服务器工具；工具文本输出等同 stdout |

`mcp_tool` 在 `hooks.md`、`hooks-reference.md` 及 raw 全集中**零匹配**。实测记录保留，但不应作为可依赖的能力写进团队配置。

### Handler 字段全表 [official-docs]

#### `command`

| 字段 | 默认 | 说明 |
| --- | --- | --- |
| `command` | 必填 | 要执行的命令 |
| `timeout` | `600` | 超时（秒） |
| `shell` | — | `bash` 或 `powershell` |
| `env` | — | 追加的环境变量 |
| `if` | — | 权限规则语法过滤，如 `"Bash(rm *)"` / `"Edit(*.ts)"` |
| `async` | `false` | 后台执行，不阻塞当轮 |
| `asyncRewake` | `false` | 后台执行，完成后唤醒 Agent 并在下一轮注入结果 |
| `rewakeMessage` / `rewakeSummary` | — | 唤醒时注入的消息 / 摘要 |
| `once` | `false` | 仅执行一次后移除（Skill frontmatter 专用） |
| `statusMessage` | — | 自定义 spinner 文案 |
| `args` | — | Exec form 参数列表 |

**Exec form vs Shell form**：设了 `args` 就直接调用二进制、**不经过 shell**（无变量展开、无管道）。Windows 上执行 `.bat` 必须显式 `cmd.exe /c` 包一层。

`asyncRewake` 在 raw 中仅出现于 `hooks.md`，参考页未列。

#### `http`

| 字段 | 默认 | 说明 |
| --- | --- | --- |
| `url` | 必填 | POST 目标 |
| `headers` | — | 请求头 |
| `allowedEnvVars` | — | 允许透传给请求的环境变量白名单 |
| `timeout` | `600` | 超时（秒） |

#### `prompt`

`timeout` 默认 `30`。运行在**独立会话**中，看不到主对话上下文；模型需返回 `{ok, reason}`。

#### `agent`

`maxTurns` 默认 `50`，`timeout` 默认 `60`。`tools` 为工具白名单。子代理**必须**调用 `StructuredOutput` 返回 `{ok, reason}`，否则视为未给出决策。

### 分组级 `async`

`async` 既可写在单个 handler 上，也可写在**事件分组**上。分组级 `async` 表示整组后台执行，结果在下一轮对话注入。

### 配置来源（三级，合并执行而非互相覆盖）

```text
~/.qoder/settings.json                    # 用户级
${project}/.qoder/settings.json           # 项目级（可 git 共享）
${project}/.qoder/settings.local.json     # 本地
```

插件通过 `hooks/hooks.json` 提供 Hook，格式为 `{ "hooks": ... }` 包裹，其中 `hooks` 字段的值与 `settings.json` 的 `hooks` 字段一致。Skill frontmatter 可内联定义 Hook（`once` 字段专用于此）。

项目级 Hook 在目录未受信任时不加载，见 [[cli-troubleshooting]]。

### 配置示例（多 Handler 类型）

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command", "command": "~/.qoder/hooks/block-rm.sh", "if": "Bash(rm *)", "timeout": 600 },
          { "type": "prompt", "prompt": "Is this Bash command safe?", "timeout": 30 },
          { "type": "http", "url": "http://localhost:8080/validate", "timeout": 10 }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          { "type": "command", "command": "eslint --fix", "async": true }
        ]
      }
    ]
  }
}
```

### Matcher 规则

| 模式 | 行为 | 示例 |
| --- | --- | --- |
| 空 / `"*"` / 省略 | 匹配所有 | — |
| 纯字母数字 | 精确匹配 | `"Bash"` |
| 含 `\|` 或 `,` | 多值列表 | `"Edit\|Write"` 或 `"Edit, Write"` |
| 含特殊字符 | JavaScript 正则 | `"mcp__memory__.*"` |

`matcher` 只对支持它的事件生效（主要是工具级事件）；不支持的事件上写了也不起作用。

### Hook 输入（stdin JSON）

**通用字段** [official-docs]：`session_id`、`transcript_path`、`cwd`、`hook_event_name`、`permission_mode`、`agent_id`、`agent_type`。

实测样例 [verified-by-api]：

`PreToolUse`：

```json
{
  "session_id": "...", "transcript_path": "...", "cwd": "...",
  "hook_event_name": "PreToolUse", "permission_mode": "bypassPermissions",
  "tool_use_id": "...", "tool_name": "Bash",
  "tool_input": { "command": "rm -rf /tmp" }
}
```

`Stop`：

```json
{
  "session_id": "...", "hook_event_name": "Stop",
  "stop_hook_active": false, "last_assistant_message": "...",
  "parent_business_info": { "product": "cli", "version": "1.0.16" }
}
```

实测独有字段 `tool_use_id`、`parent_business_info` 未出现在官方通用字段表中。

### Hook 输出（stdout JSON）[official-docs]

| 字段 | 说明 |
| --- | --- |
| `continue` | 是否继续当轮 |
| `stopReason` | 停止原因（`continue: false` 时） |
| `suppressOutput` | 抑制 Hook 输出的展示 |
| `systemMessage` | 注入一条系统消息 |
| `decision` | `allow` 或 `deny` |
| `reason` | 决策理由 |
| `hookSpecificOutput` | 事件专属输出，**必须包含 `hookEventName`** |

漏写 `hookEventName` 会直接报错：`hookSpecificOutput is missing required field "hookEventName"`。

### 运行时环境变量

`QODER_PROJECT_DIR`、`QODER_PLUGIN_ROOT`、`QODER_PLUGIN_DATA`。

### 退出码：官方 vs 实测 [disputed]

| 退出码 | 参考页 [official-docs] | 实测 [verified-by-api] |
| --- | --- | --- |
| `0` | 成功，stdout 可输出 JSON | 放行（无决策）/ 继续 |
| `1` | 归入"其他"，非阻塞错误 | **`PreToolUse` 上表示需用户确认** |
| `2` | 阻塞，stderr 作为反馈 | 阻止执行；其他事件上唤醒 Agent（`asyncRewake`） |
| 其他 | 非阻塞错误 | — |

差异集中在退出码 `1`：官方把非 `0`/`2` 全部归为"非阻塞错误"，实测在 `PreToolUse` 上观察到 `1` 触发用户确认。跨版本行为可能变化，配置时**优先只用 `0` 和 `2`**。

### 典型用例

| 场景 | 事件 | Handler | 实现 |
| --- | --- | --- | --- |
| 拦截 `rm -rf` | `PreToolUse` | `command` | `if: "Bash(rm *)"` → 退出码 2 |
| 写文件后 lint | `PostToolUse` | `command` + `async` | `eslint --fix` 后台执行 |
| 安全审计 | `PreToolUse` | `http` | POST 到安全服务判断 |
| AI 安全判断 | `PreToolUse` | `prompt` | 单轮 LLM 评估 |
| 复杂验证 | `PreToolUse` | `agent` | 子代理用工具检查后返回决策 |
| 无人值守放行/拒绝 | `PermissionRequest` | `command` | 返回 `decision.behavior` 代替弹窗 |
| 任务完成通知 | `Stop` | `command` | 发送桌面通知 |
| 子代理监控 | `SubagentStart` | `command` | 记录启动日志 |
| 文件监听 | `FileChanged` | `command` | `.env` 变化时重载环境 |
| 自定义 worktree 路径 | `WorktreeCreate` | `command` | 返回目标路径 |

### 管理与迁移

```bash
qoder hooks migrate --from-claude   # 从 Claude Code 迁移 hooks 配置
```

交互式会话中 `/hooks` 查看已加载的 Hook——这是确认配置真的生效的权威入口。

## 交叉引用

- [[cli-permission-model]] — `PreToolUse` / `PermissionRequest` 是权限管道的可编程注入点
- [[cli-reference-index]] — Hook 事件与其他参考页的速查入口
- [[cli-plugin]] — 插件通过 `hooks/hooks.json` 提供 Hook
- [[cli-subagent]] — 每个 Subagent 可配置独立 Hooks
- [[cli-tool-mcp]] — MCP 工具调用同样触发工具级 Hooks
- [[cli-skill]] — Skill frontmatter 可内联定义 Hooks（`once`）
- [[cli-agent-team]] — `TeammateIdle` 事件的来源能力
- [[cli-parallel-execution]] — `WorktreeCreate` / `WorktreeRemove` 的作用场景
- [[cli-troubleshooting]] — Hook 没触发时的检查清单
- [[cli-command-system]] — 同样存在官方/实测清单差异的对照案例

## 来源

- raw/qodercli/hooks-reference.md [official-docs] 2026-08-15
- raw/qodercli/hooks.md [official-docs] 2026-08-15
- raw/qodercli/permissions.md [official-docs] 2026-08-15
- raw/qodercli/run-tasks.md [official-docs] 2026-08-15
- qoder 1.0.16 本地实测 [verified-by-api] 2026-06-28
- Claude Code docs: https://code.claude.com/docs/en/hooks [cross-reference]
