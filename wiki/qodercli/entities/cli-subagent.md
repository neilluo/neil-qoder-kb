# CLI Subagent — 子代理系统

> 拥有独立上下文、系统提示词、工具集、模型、权限与运行上限的专职 Agent；关键规则是**同名覆盖优先级 Built-in < User < Project < Plugin < Flag**，以及**子代理不能把权限降得比父会话更严格**。

## 概述

主会话负责理解目标与编排，Subagent 负责完成一个清晰的子任务并只把**最终结果**返回主会话——中间的读取、搜索、思考过程不进主会话上下文。

适用判断：**已知具体文件或具体命令时直接用工具更高效**；Subagent 适合开放式、多步骤、需要判断和汇总的任务。

五个核心特性：上下文隔离 / 能力定制 / 并发执行 / 后台运行 / `isolation: worktree` 隔离工作区。

## 详细内容

### 内置 Subagent

`/agents` 的 `BuiltIn` 标签页在不同版本、运行模式和功能开关下**显示不同列表，以实际为准**。常用三个：

| 名称 | 能力 |
| --- | --- |
| `general-purpose` | 通用研究型。复杂搜索、多文件分析、调用链追踪、多步骤任务。**未显式指定类型时调度工具默认用它** |
| `Explore` | 快速只读代码探索。**继承可用工具后移除写入类与控制类工具**，并使用更偏探索的模型配置 |
| `Plan` | 只读方案设计。改代码前梳理实现路径、关键文件、依赖顺序、架构取舍 |

条件出现的两个：

| 名称 | 出现场景 | 能力 |
| --- | --- | --- |
| `qoder-guide` | **非 SDK 模式** | 回答 Qoder CLI 使用、配置、Skills、Agents、MCP、Hooks 问题 |
| `statusline-setup` | **TUI 模式** | 配置自定义 status line，可能读 shell 配置、创建脚本并更新设置 |

内置 Subagent 不能直接编辑。要定制就创建同名或新名的自定义 Subagent，通过来源优先级覆盖或显式调用。

### 来源与优先级（低 → 高）

| 优先级 | 来源 | 入口 | 说明 |
| --- | --- | --- | --- |
| 1 | **Built-in** | `/agents` 的 `BuiltIn` 页 | CLI 自带，不直接编辑 |
| 2 | **User** | `~/.qoder/agents/*.md` | 当前用户的多个项目生效 |
| 3 | **Project** | `.qoder/agents/*.md` | 当前项目生效，**受文件夹信任状态影响** |
| 4 | **Plugin** | 已安装插件提供 | 有插件 Subagent 时才显示 `Plugin` 页 |
| 5 | **Flag** | `--agents` JSON | 仅本次命令/会话，优先级最高 |

> **注意 Plugin 高于 Project**——插件能覆盖项目级同名定义，这与直觉相反。

被覆盖的定义在 `qoder agents list` 中标记为 **`shadowed`**。

### 四种调用方式

| 方式 | TUI | Headless |
| --- | --- | --- |
| **显式调用**（最稳定） | `使用 api-reviewer subagent 审查…` 或 `@api-reviewer …` | 同样在提示里写出名称 |
| **隐式调用** | 直接描述任务，CLI 按各 Subagent 的 `description` 判断 | `qoder -p "帮我做一次接口设计审查"` |
| **作为会话主 Agent** | `qoder --agent api-reviewer` | `qoder --agent api-reviewer -p "…"` |
| **编排多个** | 用自然语言说明先后顺序 | 同上，配 `--max-turns 10` |

两个易错点：

- **`--agent` 时该定义的 `initialPrompt` 才会作为会话初始提示**；普通 Subagent 调用不会注入 `initialPrompt`
- `/agents` 面板里的运行入口**不会切换主会话 Agent**，它等价于触发一次 `@agent-name` 调用
- `--max-turns` 是**本次 Headless 查询的总轮次上限**；要限制单个 Subagent 必须在其配置里写 `maxTurns`

必须被使用的 Subagent 一定要显式调用，别赌隐式调度。

### 管理命令

| 操作 | 命令 |
| --- | --- |
| 打开配置面板（分组展示 / 详情 / 创建 / 启用禁用 / 编辑） | `/agents` |
| 改完 `.qoder/agents/` 或 `~/.qoder/agents/` 后重载 | `/agents reload` |
| 非交互列出（含 shadowed 标记） | `qoder agents list` |
| 查看后台 Subagent 状态与结果、停止运行中任务 | `/tasks`，见 [[cli-task-tracker]] |

### Markdown 定义：frontmatter 全字段表

文件放 `.qoder/agents/<任意名>.md` 或 `~/.qoder/agents/<任意名>.md`。**文件名不决定 Subagent 名称，实际名称来自 frontmatter 的 `name`。** 正文即系统提示词。未识别字段被忽略。

| 字段 | 必需 | 取值 | 含义 |
| --- | :-: | --- | --- |
| `name` | 是 | 非空字符串 | 名称，便于自然语言引用 |
| `description` | 是 | 非空字符串 | **用途说明，CLI 据此判断何时调用** |
| `background` | 否 | 布尔 | 是否默认后台运行（需版本启用后台 Subagent 会话能力） |
| `color` | 否 | `red` `blue` `green` `yellow` `purple` `orange` `pink` `cyan` | TUI 运行时的展示颜色 |
| `disallowedTools` | 否 | 字符串或数组 | 工具黑名单，**在工具注册后移除** |
| `effort` | 否 | `low` `medium` `high` `xhigh` `max` 或正整数 | 推理强度/预算 |
| `hooks` | 否 | Hook 配置对象 | **仅作用于该 Subagent 会话**的 frontmatter hooks |
| `initialPrompt` | 否 | 字符串 | 仅在通过 `--agent` 作主 Agent 时用作初始提示 |
| `isolation` | 否 | 推荐 `worktree` | 在独立 git worktree 中运行 |
| `kind` | 否 | `local` | 当前仅支持本地 |
| `maxTurns` | 否 | 正整数 | **单次调用**最大对话轮次 |
| `mcpServers` | 否 | 服务名数组 / 内联对象 / 组合 | 额外发现 MCP 工具；能否使用仍受 `tools` 控制 |
| `memory` | 否 | `user` `project` `local` | 持久记忆作用域，**仅全局自动记忆启用时生效** |
| `model` | 否 | `inherit` `auto` `lite` `efficient` `performance` 或任意模型名 | 省略即 `inherit`，继承当前会话模型 |
| `permissionMode` | 否 | `default` `acceptEdits` `bypassPermissions` `dontAsk` `auto` `plan` | 未声明则继承父会话当前模式 |
| `skills` | 否 | 字符串或数组 | 限制可用 Skills |
| `temperature` | 否 | 数字 | 省略时 loader 写入默认温度配置 |
| `timeoutMins` | 否 | 正整数 | 单次调用最长执行分钟数 |
| `tools` | 否 | 字符串或数组，支持 `*` | 白名单；省略即当前可用工具集合 |

字段名全部是 **camelCase**（`maxTurns` / `permissionMode` / `disallowedTools`），`tools` 与 `disallowedTools` 是**平铺列表而非嵌套对象**。

完整示例：

```markdown
---
name: api-reviewer
description: Review API designs, endpoint naming, request methods, status codes, error responses, and versioning.
tools: [Read, Grep, Glob]
disallowedTools: [Write, Edit]
permissionMode: default
model: inherit
maxTurns: 8
timeoutMins: 10
color: cyan
---

You are an API design reviewer.
...
```

### 工具配置：三种写法与 `Agent(...)` 表达式

`tools` / `disallowedTools` 支持逗号分隔字符串、YAML 内联数组、YAML 列表三种等价写法。常用工具名：`Read` `Grep` `Glob` `Bash` `Write` `Edit` `WebFetch` `WebSearch` `Agent`。MCP 用全限定名，支持 `mcp__docs__search` / `mcp__docs__*` / `mcp__*`。

控制"子代理能不能再叫子代理"：

```yaml
tools: [Read, Grep, Agent(Explore, Plan)]   # 只允许再调这两个
disallowedTools: [Agent]                    # 完全不允许继续调度
```

**处理顺序：先按 `tools` 注册，再按 `disallowedTools` 移除。** MCP 工具必须先经 `mcpServers` 或全局配置**发现**、再经 `tools` **放行**才能用——只写 `mcpServers` 不等于授权。

### 权限模式：只能收紧不能……反过来

| 值 | 含义 |
| --- | --- |
| `default` | 需要确认时询问 |
| `acceptEdits` | 自动接受编辑类操作 |
| `bypassPermissions` | 跳过确认；**安全策略禁用该模式时降级为 `acceptEdits`** |
| `dontAsk` | 不主动询问，需要询问的操作被拒绝 |
| `auto` | 自动判断策略 |
| `plan` | 开启该 Subagent 自己的计划状态，**不污染主会话计划状态** |

三条硬规则：

- 未声明时**继承父会话当前模式**
- **父会话已处于 `acceptEdits` / `bypassPermissions` / `auto` 时，Subagent 不能通过自己的配置把权限降得更严格**——这是"我明明写了 `default` 却还是自动放行"的答案
- 运行时兼容大小写、下划线、连字符；`yolo` 兼容解析为 `bypassPermissions`，但公开配置建议写规范值

权限管道全貌见 [[cli-permission-model]]。

### `--agents` 临时注入（Headless / 脚本）

```bash
qoder \
  --agents '{"api-reviewer":{"description":"Review API designs","prompt":"You are an API reviewer.","tools":["Read","Grep","Glob"],"maxTurns":6}}' \
  -p "使用 api-reviewer subagent 审查 docs/api.yaml"
```

**`--agents` 用 `prompt` 字段作系统提示词**（不是正文）。JSON schema 支持：`description` `prompt` `tools` `disallowedTools` `mcpServers` `model` `effort` `color` `maxTurns` `initialPrompt` `skills` `permissionMode`。

**`timeoutMins` `temperature` `hooks` `memory` `background` `isolation` 必须走 Markdown 配置**，JSON 注入不支持。

### `settings.json` 覆盖已有 Subagent

**不能创建新 Subagent，只能覆盖已被发现的同名项**：启用状态、模型配置、运行限制、工具白名单，并**追加** MCP 服务。

```json
{
  "agents": {
    "overrides": {
      "api-reviewer": {
        "enabled": true,
        "tools": ["Read", "Grep", "Glob"],
        "runConfig": { "maxTurns": 6, "maxTimeMinutes": 10 },
        "modelConfig": {
          "model": "auto",
          "generateContentConfig": { "temperature": 0.2 }
        },
        "mcpServers": { "docs": { "command": "./scripts/docs-mcp", "args": ["--stdio"] } }
      }
    }
  }
}
```

注意这里的字段名与 frontmatter 不同：**`runConfig.maxTurns` / `runConfig.maxTimeMinutes` / `modelConfig.generateContentConfig.temperature`**。用 `"enabled": false` 可临时隐藏某个 Subagent。

### 插件 Subagent 的安全裁剪

插件提供的 Subagent 会被强制移除 **`hooks`、`mcpServers`、`permissionMode`**，`isolation` **只保留 `worktree`**。分发插件时不要依赖这几个字段。见 [[cli-plugin]]。

### 后台 Subagent 的结果去向

主会话先收到**启动结果**并继续处理不依赖它的工作；若暂时无其他工作，主会话流显示等待状态。完成后结果自动返回主会话。TUI 中用 `/tasks` 查看状态与结果或停止任务。

### 官方最佳实践

- 一个 Subagent 一种清晰职责，别把审查/实现/测试/发布塞进同一提示词
- **`description` 写给调度器看，正文写给 Subagent 自己看**，两者都要具体
- 默认先给只读工具，需要写入时再加 `Edit` / `Write` / `Bash`
- 高风险 Subagent 必设 `maxTurns` + `timeoutMins` + 明确 `permissionMode`
- 用 `isolation: worktree` 后，**结果返回时要检查 worktree 路径和实际 diff**
- 依赖 MCP 时同时写 `mcpServers` 和 `tools`
- 项目级适合提交版本控制，用户级适合个人跨项目工作流
- **改配置后先显式调用测试，再依赖隐式调度**

### 排查清单

| 症状 | 检查 |
| --- | --- |
| 项目级 Subagent 没出现 | 路径 `.qoder/agents/<name>.md`、frontmatter 有 `name` + `description`、**项目已被信任**、`/agents reload`、看面板加载错误 |
| 同名没按预期生效 | 优先级 Built-in < User < Project < **Plugin** < Flag；`qoder agents list` 看 shadowed |
| 用不了 MCP 工具 | `mcpServers` 发现了吗 → `tools` 放行了吗 |
| 权限没变严格 | 父会话是否已在 `acceptEdits` / `bypassPermissions` / `auto` |

## 交叉引用

- [[cli-agent-team]] — 多 Subagent 的团队化协作编排
- [[cli-permission-model]] — 权限管道、模式继承与 `disableYoloMode` 降级
- [[cli-parallel-execution]] — `isolation: worktree` 的 worktree 机制细节
- [[cli-task-tracker]] — `/tasks` 查看后台 Subagent 状态
- [[cli-skill]] — Skill 提供知识，Subagent 执行任务；`skills` 字段可限制范围
- [[cli-plugin]] — 插件 Subagent 的安全裁剪与 Plugin 优先级
- [[cli-tool-mcp]] — `mcpServers` 与 MCP 工具全限定名
- [[cli-model]] — `model: inherit` 与 `effort` 五档
- [[cli-hook-system]] — frontmatter `hooks` 只作用于该 Subagent
- [[cli-workflow-engine]] — 动态工作流用 Subagent 作执行单元
- [[cli-memory-system]] — `memory` 作用域依赖全局自动记忆能力
- [[cli-reference-index]] — `--agent` / `--agents` / `agents list` 速查
- [[managed-agents-threading]] — Cloud Agents 的多 Agent 对比

## 来源

- raw/qodercli/subagent.md [official-docs] 2026-08-15
- raw/qodercli/agent-teams.md [official-docs] 2026-08-15
