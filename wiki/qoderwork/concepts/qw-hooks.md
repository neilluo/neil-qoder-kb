# QoderWork Hooks

> QoderWork 的确定性执行拦截机制：12 个生命周期事件、**仅 `command` 一种 handler**、**仅用户级 `~/.qoderwork/settings.json`**、超时默认 60 秒、**不注入环境变量**、改配置需重启。

## 概述

Hooks 让你在 QoderWork 执行的关键节点插入自定义逻辑，无需改动任何代码——编辑一个 JSON 配置文件即可。与写进 Prompt 的指令不同，Hooks 是**确定性的**：只要事件触发，脚本就一定执行，不受模型理解偏差影响。

QoderWork 的 Hook 体系是三个 Qoder 产品中**最保守的一份**：事件集与 `[[desktop-hook-system]]` 完全同集（12 个），但 handler 只剩 `command`，配置只认用户级一份文件，且与 `~/.qoder/` 完全隔离。

## 详细内容

### 配置位置与生效方式

| 位置 | 作用域 | 说明 |
| :--- | :--- | :--- |
| `~/.qoderwork/settings.json` | 用户级（全局） | **唯一**加载位置，对所有 QoderWork 会话生效 |

两个关键限制：

1. **没有项目级配置**。官方「配置文件位置」表只有上面这一行，没有 `${project}/.qoderwork/settings.json`。这意味着 Hook 无法随仓库分发给团队——与 CLI / Desktop 的「项目级可提交 Git」形成鲜明对比。
2. **暂不支持热加载**。改完配置必须**重启 QoderWork** 才生效，调试时要把重启计入循环成本。

配置目录 `~/.qoderwork/` 独立于 CLI / Desktop 共用的 `~/.qoder/`。所以：**已有的 CLI Hook 配置不会被 QoderWork 读到，需要单独复制一份并降级改写**（去掉 `http` / `prompt` / `agent` handler、去掉 `if` / `async` 字段）。同一目录也是 `[[qw-install]]` 里卸载时要删除的那个目录。

### 配置格式

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "~/.qoderwork/hooks/block-rm.sh",
            "timeout": 60
          }
        ]
      }
    ]
  }
}
```

| 字段 | 必填 | 说明 |
| :--- | :--- | :--- |
| `type` | **是** | 固定为 `"command"` |
| `command` | **是** | 要执行的 shell 命令 |
| `timeout` | 否 | 超时时间（秒），**默认 60** |
| `matcher` | 否 | 匹配条件，不填则匹配所有 |

一个事件下可配置多个 matcher 分组，每个分组可包含多个 Hook 命令。

### matcher 匹配规则

| 写法 | 含义 | 示例 |
| :--- | :--- | :--- |
| 不填或 `"*"` | 匹配所有 | 所有工具都会触发 |
| 精确值 | 精确匹配 | `"Bash"` 只在 Bash 工具时触发 |
| `\|` 分隔 | 匹配多个值 | `"Write\|Edit"` 在 Write 或 Edit 时触发 |
| 正则表达式 | 正则匹配 | `"mcp__.*"` 匹配所有 MCP 工具（见 [[qw-connector]]） |

不同事件的 matcher 匹配的是**不同字段**（工具名 / 会话来源 / 通知类型 / Agent 类型），见下表。

### 输入输出协议

**输入**：脚本通过 **stdin** 接收 JSON。所有事件通用字段：

| 字段 | 说明 |
| :--- | :--- |
| `session_id` | 当前会话 ID |
| `cwd` | 当前工作目录 |
| `hook_event_name` | 触发的事件名称 |

**QoderWork 目前不会向 Hook 脚本注入任何环境变量**——所有数据只能从 stdin JSON 解析。这条最容易踩坑：Desktop 提供 `QODER_SESSION_ID` / `QODER_TOOL_NAME` / `QODER_CWD` / `QODER_TRANSCRIPT_PATH` / `QODER_TOOL_INPUT_FILE_PATH` 五个变量，直接搬过来的脚本会读到空值。标准起手式：

```bash
#!/bin/bash
input=$(cat)
tool_name=$(echo "$input" | jq -r '.tool_name')
```

**输出**：

| exit code | 行为 |
| :--- | :--- |
| `0` | 成功。此时才会解析 stdout JSON 做精细控制 |
| `2` | **阻塞**，stderr 内容注入对话（仅对支持阻塞的事件生效） |
| 其他 | 非阻塞错误，stdout 被忽略 |

支持阻塞的事件只有三个：`PreToolUse`（阻止工具执行）、`Stop` 与 `SubagentStop`（阻止停止，让 Agent 继续干）。

### 12 个事件

| 事件 | 触发时机 | matcher 匹配 | 额外输入字段 |
| :--- | :--- | :--- | :--- |
| `SessionStart` | 会话开始 | 会话来源：`startup` / `resume` / `compact` | `source`、`model` |
| `SessionEnd` | 会话结束 | 结束原因：`prompt_input_exit` / `other` | `reason` |
| `UserPromptSubmit` | 用户提交 Prompt 后、Agent 处理前 | — | `prompt` |
| `PreToolUse` | 工具执行前（**可阻止**） | 工具名（`Bash` / `Write` / `Edit` / `Read` / `Glob` / `Grep` / `mcp__server__tool`） | `tool_name`、`tool_input`、`tool_use_id` |
| `PostToolUse` | 工具执行**成功后** | 工具名 | `tool_name`、`tool_input`、`tool_response`、`tool_use_id` |
| `PostToolUseFailure` | 工具执行**失败后** | 工具名 | `tool_name`、`tool_input`、`tool_use_id`、`error`、`is_interrupt` |
| `Stop` | 主 Agent 完成响应、无待执行工具调用（**可阻止**） | — | — |
| `SubagentStart` | 子 Agent 启动 | Agent 类型名 | `agent_id`、`agent_type` |
| `SubagentStop` | 子 Agent 完成（**可阻止**） | Agent 类型名 | `agent_id`、`agent_type` |
| `PreCompact` | 上下文压缩前 | 触发方式：`manual` / `auto` | `trigger`、`custom_instructions` |
| `Notification` | 通知事件 | 通知类型：`permission` / `result` | `message`、`title`、`notification_type` |
| `PermissionRequest` | 工具执行需要用户授权时 | 工具名 | `tool_name`、`tool_input` |

`SubagentStart` / `SubagentStop` 的存在证实 QoderWork 内部同样跑多 Agent（`agent_type` 示例值为 `task`），这一点在面向用户的界面里是不可见的。

### 与 CLI / Desktop Hook 体系的差异

这是三份 Hook 体系最容易混淆的地方，逐维对照：

| 维度 | **QoderWork** | `[[desktop-hook-system]]` | `[[cli-hook-system]]` |
| :--- | :--- | :--- | :--- |
| **事件数** | **12**（见上表） | **12（与 QoderWork 完全同集）** | 27 / 23 / 30 三份互不一致的清单 |
| **Handler 类型** | **仅 `command`** | `command`、`http` | `command`、`http`、`prompt`、`agent`（+ `mcp_tool` [disputed]） |
| **配置位置** | 仅 `~/.qoderwork/settings.json`（用户级） | `~/.qoder/settings.json` + `${project}/.qoder/settings.json`，**与 CLI 共享同一套文件** | 用户级 + 项目级 `.qoder/settings.json`，另可由插件 `hooks/hooks.json`、Skill frontmatter 提供 |
| **随仓库分发** | ❌ 不支持 | ✔ 项目级可提交 Git | ✔ 项目级 + 插件 + Skill 三条路径 |
| **`timeout` 默认** | **60 秒** | 30 秒 | 600 秒（`command`/`http`）、`prompt` 30、`agent` 60 |
| **环境变量注入** | ❌ 明确声明不注入 | ✔ 5 个 `QODER_*` | ✔ 有 |
| **条件 / 异步字段** | ❌ 无 | `if` / `async` / `asyncRewake` / `statusMessage` | `if` / `async` / `asyncRewake` / `once`（Skill 内联） |
| **工具名映射** | 未提及 | ✔ Qoder 原生名 ↔ Claude Code 兼容名双向映射 | — |
| **热加载** | ❌ 需重启应用 | 未提及 | 未提及 |

**迁移结论**：Desktop / CLI → QoderWork 是**能力降级**方向，事件名可原样复用，但要做三件事——① 把 `http` / `prompt` / `agent` handler 改写成 `command`（`http` 用 `curl` 包一层，`prompt` / `agent` 只能改成 `exit 2` 阻断 + 在 stderr 里引导 Agent 调用 `[[qw-skill]]`）；② 删掉 `if` / `async` 等字段，改用脚本内 `if` 判断；③ 把所有读环境变量的地方改成解析 stdin JSON。

### 场景示例

**桌面通知**（`Notification` 事件，无 matcher 匹配全部）：

```bash
#!/bin/bash
input=$(cat)
message=$(echo "$input" | jq -r '.message')

if echo "$message" | grep -q "^Agent"; then
  osascript -e 'display notification "任务执行完成" with title "QoderWork"'
else
  osascript -e 'display notification "任务需要授权" with title "QoderWork"'
fi
exit 0
```

与 `[[qw-settings]]` 中的「桌面通知 / 声音通知」开关相比，Hook 版本的价值在于**可以自定义通知内容与分流逻辑**。

**写文件后自动 lint**：事件 `PostToolUse`、matcher `Write|Edit`，脚本内按扩展名调 `npx eslint "$file_path" --fix`。

**让 Agent 继续工作**：事件 `Stop`，脚本检查 `git status --porcelain`，非空则 `echo "..." >&2; exit 2`，Agent 会读到这条消息并继续干活。

### 待澄清 / 存疑

- **项目级 Hook 是否真的不支持** `[disputed]`：官方「配置文件位置」表只列用户级一份，但同一页的 auto-lint 示例把脚本路径写成 `${project}/.qoderwork/hooks/auto-lint.sh`、配置里写相对路径 `.qoderwork/hooks/auto-lint.sh`。这暗示**至少脚本路径会相对工作目录解析**，甚至可能存在未文档化的项目级 `settings.json`。写团队配置时按「只有用户级」处理最稳妥。
- **版本归属未知**：`[[rn-qoderwork]]` 覆盖到 0.9.12 都没有提到 Hooks 上线，无法给出最低可用版本。
- stdout JSON 的**具体可用字段**官方只说「见各事件说明」，但各事件段落并未列出任何 stdout 字段，实际可控范围待验证。

## 交叉引用

- [[desktop-hook-system]] — 事件集完全同集的对照实现，多 `http` handler、多项目级配置、多 5 个环境变量
- [[cli-hook-system]] — 能力最全的一份：5 种 handler、`if`/`async`、插件与 Skill 内联 Hook
- [[qw-skill]] — `exit 2` 阻断 + stderr 引导，是 QoderWork 缺失 `agent` handler 后触发复杂逻辑的唯一替代路径
- [[qw-connector]] — MCP 工具名形如 `mcp__server__tool`，可用 `"mcp__.*"` 正则统一拦截
- [[qw-settings]] — 内置的通知 / 权限开关；Hook 与它是「可编程」与「开箱即用」的关系
- [[qw-install]] — `~/.qoderwork/` 就是卸载时要清理的配置目录
- [[qw-scheduled-task]] — 定时任务同样触发完整会话，Hook 会照常生效
- [[qw-memory]] — 意识系统的自动反思属于模型侧行为，Hook 属于确定性侧，两者互补
- [[rn-qoderwork]] — 版本演进记录（Hooks 尚未在其中出现）

## 来源

- raw/qoderwork/hooks.md [official-docs] 2026-08-15
- raw/qoderdesktop/extensions/hooks.md [official-docs] — 对照来源，经 wiki/qoderdesktop/concepts/desktop-hook-system.md 汇总
- raw/qodercli/hooks.md、raw/qodercli/hooks-reference.md [official-docs] — 对照来源，经 wiki/qodercli/concepts/cli-hook-system.md 汇总
- raw/qoderwork/settings.md [official-docs] 2026-08-15 — 内置通知开关对比
