# Desktop Hook System — 桌面端钩子系统

> IDE / JetBrains 插件的 Agent 执行拦截机制：**12 个生命周期事件**、`command` 与 `http` 两种 handler、与 CLI **共享同一套 `settings.json`**，并支持 Qoder 原生名 ↔ Claude Code 兼容名的**工具名双向映射**。

## 概述

Hooks 在 Agent 生命周期的关键节点执行你的脚本，是**确定性**手段 —— 不受模型理解偏差影响。Rules 是"希望它遵守"，Hooks 是"它必须过"。安全、合规、质量门禁这三类需求都应落到 Hooks 而不是提示词。

**核心事实（本知识库既有结论，已按新 raw 核对为真）**：IDE / JB 插件与 CLI **共享同一套配置文件**，底层引擎一致；**但各入口只执行自身支持的事件**。

## 详细内容

### 12 个事件（IDE / JB 插件支持）

| 事件 | 触发时机 | 可阻断 |
|------|---------|-------|
| `SessionStart` | 会话启动或恢复时 | 否 |
| `UserPromptSubmit` | 用户提交 Prompt 后、Agent 处理前 | **是** |
| `PreToolUse` | 工具调用执行前 | **是** |
| `PermissionRequest` | 工具需要用户授权时 | **是** |
| `PostToolUse` | 工具调用成功后 | 否 |
| `PostToolUseFailure` | 工具调用失败后 | 否 |
| `SubagentStart` | 子代理启动时 | 否 |
| `SubagentStop` | 子代理停止时 | 否 |
| `Stop` | Agent 完成响应时 | **是** |
| `SessionEnd` | 会话结束时 | 否 |
| `PreCompact` | 上下文压缩前 | 否 |
| `Notification` | 发出面向用户的通知时 | 否 |

### 配置文件三级与优先级

| 位置 | 层级 | 共享性 |
|------|------|--------|
| `~/.qoder/settings.json` | 用户级 | 不可共享 |
| `.qoder/settings.json` | 项目级 | **可提交 Git** |
| `.qoder/settings.local.json` | 项目本地 | 应 gitignore |

**三级配置合并执行，优先级低 → 高依次触发**；任一 Hook 返回 `exit 2` 则终止后续执行。

⚠️ **不支持热加载** —— 改完配置必须**重启 IDE**。

### 配置字段（8 个）

| 字段 | 必填 | 说明 |
|------|------|------|
| `type` | **是** | `"command"` 或 `"http"` |
| `command` | **是** | 要执行的命令 / 目标地址 |
| `timeout` | 否 | **单位秒，默认 30** |
| `matcher` | 否 | 匹配规则（工具名 / 通知类型 / compact 触发方式，视事件而定） |
| `if` | 否 | 条件表达式，形如 `"ToolName"` 或 `"ToolName(arg_pattern)"` |
| `async` | 否 | 后台执行，**不阻塞** Agent |
| `asyncRewake` | 否 | 后台执行，**结果可唤醒模型** |
| `statusMessage` | 否 | 状态栏显示的描述 |

**Handler 类型只支持 `command` 与 `http`** —— 不支持 `prompt` / `agent`。这条限制直接影响"让 Hook 触发另一个 Agent"这类玩法，只能绕：`http` 调外部服务，或用 `exit 2` 阻断并在 `reason` 里引导 Agent 调 Skill。

### 工具名双向映射（Desktop 关键知识）

matcher / `if` 中两套名字**等价可用**：

| Qoder 原生名 | 兼容名 | 说明 |
|-------------|-------|------|
| `run_in_terminal` | `Bash` | 执行 shell 命令 |
| `read_file` | `Read` | 读取文件 |
| `create_file` | `Write` | 创建/写入文件 |
| `search_replace` | `Edit` | 字符串替换编辑 |
| `edit_file` | — | 编辑文件（无兼容名） |
| `delete_file` | — | 删除文件 |
| `get_terminal_output` | — | 读取终端输出 |
| `grep_code` | `Grep` | 搜索文件内容 |
| `search_file` | `Glob` | 文件名匹配 |
| `list_dir` | `LS` | 列出目录 |
| `Agent` | `Task` | 启动子代理（**旧称 `task`，已更名为 `Agent`**） |
| `Skill` | — | 调用 Skill |
| `search_web` | `WebSearch` | 网页搜索 |
| `fetch_content` | `WebFetch` | 获取网页内容 |
| `todo_write` | `TodoWrite` | 写入 TODO |
| `ask_user_question` | — | 向用户提问 |
| `search_memory` | — | 检索记忆 |
| `update_memory` | — | 更新记忆 |
| `switch_mode` | — | 切换模式 |
| `create_plan` | — | 创建计划 |
| `run_preview` | — | 运行预览 |
| `get_problems` | — | 获取诊断问题 |
| `fetch_rules` | — | 拉取规则 |
| `ImageGen` | — | 图像生成 |
| `mcp__<server>__<tool>` | 同左 | MCP 工具，见 [[desktop-mcp]] |

⚠️ **`task` → `Agent` 的更名是破坏性变更**：旧配置里写 `"matcher": "task"` 的 Hook 可能不再命中，需改为 `Agent` 或 `Task`。[inferred]

### stdin 公共输入字段（15 个）

| 字段 | 说明 |
|------|------|
| `session_id` | **必有** 会话 ID |
| `cwd` | **必有** 工作目录 |
| `hook_event_name` | **必有** 事件名 |
| `transcript_path` | **必有** 会话记录路径 |
| `request_set_id` | 请求集 ID |
| `tool_name` | 工具名（工具类事件） |
| `tool_input` | 工具入参 |
| `tool_response` | 工具返回（**IDE 通常为字符串**） |
| `extra.email` | 用户邮箱 |
| `extra.repo` | 仓库 |
| `extra.branch` | 分支 |
| `extra.request_time` | 请求时间 |
| `extra.response_time` | 响应时间 |
| `extra.full_diff_text` | **仅编辑类工具的 `PostToolUse`** 提供完整 diff |

除前 4 个外，其余字段都应**按可选消费**（用 `jq` 时给默认值），否则换个事件就崩。

### 退出码协议

| Exit Code | 含义 | 行为 |
|-----------|------|------|
| `0` | 成功 | 继续，尝试解析 stdout JSON |
| `2` | 阻断 | 停止操作，**stderr 注入对话**（仅对支持阻断的事件生效） |
| 其他 | 非阻断错误 | stderr 显示给用户，继续执行 |

**IDE 对退出码 0 和 2 都会尝试解析 stdout JSON** —— 阻断时也能顺带回传结构化信息。

### 公共 stdout 字段（6 个）

`systemMessage`、`continueWithPrompt`、`decision`（取 `"block"`）、`reason`、`updatedToolOutput`、`hookSpecificOutput`。

### 环境变量（5 个）

`QODER_SESSION_ID`、`QODER_TOOL_NAME`、`QODER_CWD`、`QODER_TRANSCRIPT_PATH`、`QODER_TOOL_INPUT_FILE_PATH`。

写脚本时优先用环境变量取常用值，比每次 `jq` 解析 stdin 省事。

### 各事件专属字段

| 事件 | 输入专属字段 | 输出专属字段 |
|------|-------------|-------------|
| `SessionStart` | `type`（IDE 传 `"startup"`）、`model` | — |
| `UserPromptSubmit` | — | `hookSpecificOutput.additionalContext` |
| `PreToolUse` | — | `permissionDecision`（`allow`/`deny`/`ask`）、`permissionDecisionReason`、`updatedInput`、`additionalContext` |
| `PermissionRequest` | — | 同 `PreToolUse` 三字段 |
| `PostToolUse` | — | `feedback` |
| `PostToolUseFailure` | `error`、`is_interrupt` | — |
| `Stop` | `stop_hook_active`、`last_assistant_message` | `decision: "block"` + `reason` |
| `SubagentStart` / `SubagentStop` | `agent_id`、`agent_type`、`stop_hook_active`、`agent_transcript_path`、`last_assistant_message` | — |
| `SessionEnd` | `reason`（历史 matcher 曾用 `exit_reason`） | — |
| `PreCompact` | `trigger`、`custom_instructions`；matcher 匹配 `manual` / `auto` | — |
| `Notification` | `notification_type`、`title`、`message`；matcher 匹配通知类型 | `additionalContext` |

🚨 **`Stop` 事件必须检查 `stop_hook_active`**：为 `true` 时应直接 `exit 0`，否则会形成"阻断 → 重新响应 → 再阻断"的死循环。

### stdout JSON 示例

`PreToolUse`（拦截危险命令）：

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "deny",
    "permissionDecisionReason": "禁止在生产分支执行 force push",
    "updatedInput": { "command": "git push" },
    "additionalContext": "请改用 PR 流程"
  }
}
```

`UserPromptSubmit`（注入上下文）：

```json
{
  "hookSpecificOutput": {
    "hookEventName": "UserPromptSubmit",
    "additionalContext": "本项目所有改动必须先跑 make lint"
  }
}
```

`PostToolUse`（回传 lint 结果）：

```json
{ "hookSpecificOutput": { "hookEventName": "PostToolUse", "feedback": "lint: 2 warnings" } }
```

### 八个典型应用场景

1. **Prompt 增强** — `UserPromptSubmit` 注入 Skill / 项目上下文；
2. **敏感 Prompt 阻断** — `UserPromptSubmit` + `exit 2`；
3. **Rule / Skill 使用统计** — `PreToolUse` 打点；
4. **文件编辑追踪** — `PostToolUse` 读 `extra.full_diff_text`；
5. **全局使用统计** — `SessionStart` / `SessionEnd`；
6. **危险命令阻断** — `PreToolUse` 匹配 `run_in_terminal` / `Bash`；
7. **`Stop` 质量门禁** — 编译/测试不过就 `decision: "block"`，把 Spec 验收标准变成硬约束（见 [[desktop-spec-driven]]）；
8. **Harness 自进化** — 因只支持 `command`/`http`，两条路径：**A** 用 `http` 调外部分析服务；**B** 用 `exit 2` 阻断并在 `reason` 里引导 Agent 执行复盘 Skill。配套的官方自检能力见 [[desktop-better-harness]]。

### 注意事项

- **超时后脚本被终止，按放行处理** —— 门禁脚本必须跑得快，否则等于没有门禁；
- 多级配置按优先级低 → 高依次执行，任一 `exit 2` 终止后续；
- 官方示例脚本**依赖 `jq`**（`brew install jq`）。

### Desktop 与 CLI 的差异边界

| 维度 | Desktop（IDE / JB） | CLI（见 [[cli-hook-system]]） |
|------|--------------------|------|
| 配置文件 | **完全共享同一套 `settings.json`** | 同 |
| 事件集 | **12 个**（本页表格） | 更多事件；**各入口只执行自身支持的事件** |
| Handler | `command` / `http` | 更多类型 |
| 热加载 | **不支持，需重启 IDE** | — |
| 工具名 | 原生名 ↔ 兼容名双向映射（本页表格） | 名称体系一致 |

因为配置共享，**写 Hook 时要注意"这条会不会在另一个入口触发"** —— 只想约束 IDE 的逻辑应在脚本里检查 `hook_event_name` 与环境变量。

### 文档演进（历史结论修正）

本页早期版本依据旧官方文档记录为「**5 事件 + 仅 command handler + 超时固定 30s 不可自定义**」，并推断"与 CLI 共用引擎，实际能力极大概率完整"。新 raw 已证实该推断方向正确：事件扩到 12 个、handler 增加 `http`、`timeout` 可按 Hook 配置、新增 `if` / `async` / `asyncRewake` / `statusMessage` 四字段、工具名映射从 12 行扩到 24 行。旧的"5 事件"结论**已被官方文档取代，不再适用**。

## 交叉引用

- [[cli-hook-system]] — CLI 版钩子系统，共享配置文件、事件集更大
- [[desktop-rules]] — 规则影响 prompt，Hooks 拦截执行，互补关系
- [[desktop-agent-mode]] — Hooks 在 Agent 生命周期中的触发位置
- [[desktop-security-audit]] — 本地 Hook 脚本实现的三重安全检测（逆向分析）
- [[desktop-mcp]] — MCP 工具在 matcher 中的命名 `mcp__<server>__<tool>`
- [[desktop-execution-env]] — Experts 模式不查黑名单，需靠 Hooks 兜底
- [[desktop-better-harness]] — Hooks 作为被评估的 Harness 资产
- [[desktop-extensions-guide]] — Hooks 与 Skill / Subagent / Plugin 的定位区别

## 来源

- raw/qoderdesktop/extensions/hooks.md [official-docs] 2026-08-15
- 旧版 docs.qoder.com/zh/extensions/hooks（5 事件表述）[official-docs] 2026-06-28（已被上条取代）
- CLI 实测交叉引用 [verified-by-api] 2026-06-28
