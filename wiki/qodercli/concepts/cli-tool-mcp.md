# CLI Tool & MCP — 工具体系与 MCP 集成

> 内置工具与 MCP 工具共用同一个 `/tools` 视图和同一套权限系统；**「工具可见」与「工具允许执行」是两件独立的事**，前者由 `--tools` / `tools.exclude` 控制，后者由权限规则控制。

## 概述

工具是 CLI 触达真实世界的唯一途径：搜索读取项目、修改文件、执行命令、抓取网页、维护上下文，以及通过 MCP 接入外部服务。

实际可用的工具集合是四个因素的交集：**当前会话、已启用的功能开关、MCP 配置、权限设置**。TUI 里用 `/tools` 查看本次会话真实可用的清单——这比任何文档都准。

两个高价值事实：**MCP 懒加载可把首轮 prompt token 从「全部工具 schema」压到 3 个 meta 工具**；**记忆与 Skills 不是安全边界**，要强制策略必须用权限规则或 Hooks。

## 详细内容

### 内置工具六大类

| 类别 | 能力 |
| --- | --- |
| **搜索与探索** | 查找文件、搜索代码/文本/配置、浏览目录结构、Web 搜索、获取指定网页内容 |
| **读取项目上下文** | 查看源码/文档/配置；**文件过大时只读相关片段**；支持时读取 PDF 等文档格式 |
| **编辑文件** | 定向修改已有文件、创建新文件、编辑 Notebook |
| **执行命令** | 运行构建/测试/打包/Git 检查/自定义 shell；跟踪长任务 |
| **管理上下文** | 跟踪任务、向用户澄清提问、管理记忆、使用 Skills、进出 Plan Mode |
| **分派与自动化** | Subagents、Workflows、Goals、Worktrees、定时任务 |

分派类能力的可用范围取决于产品配置与功能开关，不是所有环境都有。

### 后台命令与事件监控

两种异步执行模式，语义不同：

| 模式 | 触发条件 | 行为 |
| --- | --- | --- |
| **后台任务** | 后续工作不依赖命令的即时结果，或**明确要求后台运行** | 主会话继续处理其他工作；任务完成/失败/需处理时结果**自动返回所属会话** |
| **事件监控** | 日志、部署状态、测试观察等持续产生事件的场景 | 监控命令**每输出一个完整行就作为一个事件**通知主会话 |

```text
后台任务启动 → 主会话继续工作 → 完成通知返回 → 主会话处理结果
```

两条关键约束：

- **明确要求后台运行的命令，无论执行时间长短都会建立后台任务**——不是只有慢命令才后台化
- 监控命令**应只输出需要关注的事件**，不要直接转发高频完整日志，否则每一行都变成一次事件通知

结果自动回流意味着**不需要反复询问进度或写轮询命令**。查看与停止入口是 `/tasks`，见 [[cli-task-tracker]]。

### Shell 命令前缀 wrapper

启用后 Bash 工具的行为变化：

- wrapper 在**完整 shell 命令组装完成之后**才被调用
- **权限检查和命令展示仍使用原始命令**，不是 wrapper 后的命令
- wrapper 必须执行收到的单个命令参数，并**保留进程输入输出和退出状态**
- 同一机制也用于启动 stdio MCP 服务（收到的是经 shell 引号处理的可执行文件+参数字符串）；**配置值必须是单个可执行文件路径**
- 该设置**不影响 `sse` / `http` / `ws` 类型的 MCP 服务**

### 控制工具使用：可见性 vs 执行权

| 控制项 | 作用面 | 生效时机 |
| --- | --- | --- |
| `--tools` | 限制本次会话中**可见**的工具 | 会话级 |
| `--allowed-tools` | 预先允许指定工具或工具模式 | 会话级 |
| `--disallowed-tools` | 阻止指定工具或工具模式 | 会话级 |
| `tools.exclude` | **启动时从发现结果中移除**工具 | 配置级 |
| `permissions.allow` / `ask` / `deny` | 持久化权限规则 | 配置级 |

```shell
# 只读探索：既限制可见，又预先放行
qoder --tools Read Grep Glob --allowed-tools 'Read,Grep,Glob'

# 允许常用状态检查命令
qoder --allowed-tools 'Read,Grep,Bash(git status)'

# 非交互式审查中禁止文件编辑
qoder -p "review this repository" --disallowed-tools 'Write,Edit'
```

`tools.exclude` 与 `--tools` 的区别：前者在**发现阶段**就移除，工具根本不注册；后者是在已注册的工具里筛选可见集合。

### 内置 Subagent 与 Bundled Skills 清单

内置 Subagent（详见 [[cli-subagent]]）：

| Agent | 用途 | 约束 |
| --- | --- | --- |
| `general-purpose` | 大多数用户请求与复杂多步任务 | 可用全部工具 |
| `Explore` | 只读检索与理解代码，**可指定彻底程度（快速/中等/非常彻底）** | 只读；禁用写入与状态变更类工具；**使用轻量模型** |
| `Plan` | 设计实施方案，给出步骤、关键文件与架构取舍 | 只读；禁用写入与状态变更类工具；**继承当前会话模型** |
| `statusline-setup` | 配置状态栏 | **仅交互式界面可用，SDK 模式不注册** |
| `qoder-guide` | 回答 Qoder CLI 功能与用法问题 | 仅交互式界面可用；只读工具集 |

内置 Bundled Skills（详见 [[cli-skill]]）：

| Skill | 用途 | 前置条件 |
| --- | --- | --- |
| `loop` | 按固定间隔重复执行提示或斜杠命令 | 见 [[cli-loop-system]] |
| `remember` | 评审自动积累的记忆条目，建议晋升到说明文件，识别过期/冲突/重复条目 | **需启用自动记忆** |
| `run` | 启动并驱动项目实际应用，观察改动的运行时效果 | — |
| `run-skill-generator` | 创建或改进项目专属的 `run` 技能 | — |
| `batch` | **在隔离 git worktree 中生成并行工作代理**，跨多文件批量改动 | **需当前目录为 git 仓库** |
| `debug` | 调试助手，定位与修复问题 | — |
| `quest` | 智能工作流编排器，通过专用子代理引导功能开发 | — |
| `verify` | 验证结果是否符合预期 | — |
| `security-scan` | Qoder 云端安全扫描，**支持 L2 轻量与 L3 深度评审** | — |
| `simplify` | 简化代码或流程 | — |
| `mcp-config` | 管理 MCP 服务器配置 | — |

`agents.overrides` 可对特定内置 Agent 覆盖模型、工具或运行配置，也可整体禁用某个 Agent。

### MCP 传输类型（5 种）

| 类型 | 说明 |
| --- | --- |
| `stdio`（默认） | 启动子进程，通过 stdin/stdout 交互 |
| `sse` | 通过 Server-Sent Events HTTP 连接 |
| `http` / `streamable-http` | 通过 HTTP（JSON-RPC + 可选流式）连接 |
| `ws` | 通过 WebSocket / TCP 连接 |
| `sdk` | **内置 SDK 级别的服务器（进程内）** |

`sdk` 类型只出现在参考页、不出现在使用指南的 `-t` 选项里——它面向 SDK 嵌入场景，见 [[sdk-overview]]。

### MCP 配置字段

```json
{
  "mcpServers": {
    "my-server": {
      "command": "node",
      "args": ["./mcp-server.js"],
      "env": { "API_KEY": "..." },
      "cwd": "/path/to/dir"
    }
  }
}
```

按传输类型的专属字段：

| 类型 | 字段 |
| --- | --- |
| `stdio` | `command`（string）/ `args`（string[]）/ `env`（object）/ `cwd`（string） |
| `sse` | `url` / `type: "sse"` / `headers`（可含认证） |
| `http` | `url` / `type: "http"` / `headers` |
| `ws` | `tcp`（object，含 host/port）/ `type: "ws"` |

通用可选字段（**这张表是排障和加固的主要抓手**）：

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `timeout` | number | 连接/请求超时（**毫秒**） |
| `type` | string | 显式指定传输类型 |
| `description` | string | 服务器描述，用于管理视图展示 |
| `trust` | boolean | **信任该服务器，调用其工具时跳过确认** |
| `includeTools` | string[] | **仅注册**列出的工具 |
| `excludeTools` | string[] | 排除列出的工具 |
| `disabled` | boolean | 禁用该服务器（**保留配置不删除**） |
| `alwaysAllow` | string[] | 无需确认、始终允许的工具名列表 |
| `oauth` | object | OAuth 配置：`enabled` / `clientId` / `clientSecret` / `authorizationUrl` / `tokenUrl` / `scopes` / `callbackPort` 等 |

`trust: true` 与 `alwaysAllow` 的差别：前者是整个服务器免确认，后者是白名单到工具粒度。

### 配置作用范围与覆盖顺序

| 层级 | 位置 | 说明 |
| --- | --- | --- |
| 用户级 | `~/.qoder/settings.json` → `mcpServers` | 对所有项目可用 |
| 项目级 | `<项目>/.qoder/settings.json` → `mcpServers` | **需批准后可用**（安全考虑） |
| 项目级 | `<项目>/.mcp.json` | **需带顶层 `mcpServers` 键**；需批准后可用；通常随项目提交 |
| 本地级 | `<项目>/.qoder/settings.local.json` → `mcpServers` | 仅本机当前项目；**`-s` 的默认作用域**；**仅在目录受信任时加载** |
| 插件 | 插件目录下的 `.mcp.json` 或 `mcp.json` | 随插件安装加载，见 [[cli-plugin]] |
| CLI 参数 | `--mcp-config <path>` / `--settings` | 仅本次会话有效 |

**同名服务器覆盖顺序（后者覆盖前者）**：用户级 → 项目级 `settings.json` → 项目级 `.mcp.json` → 本地级 → CLI 参数。

`qoder mcp add -s` 的三个作用域取值：`user`（当前账号全部项目）/ `local`（**默认**，本机当前项目）/ `project`（随项目共享）。

### 项目级服务器的批准机制

项目级 MCP 服务器**默认需要逐个批准**——这是防止克隆仓库自带恶意 MCP 的设计。两种跳过方式：

```json
{
  "mcp": {
    "enableAllProjectMcpServers": true,
    "enabledProjectMcpServers": ["playwright", "context7"]
  }
}
```

两项都在 `settings.json` 的 `mcp` 分组下，**修改后需重启**。

### 懒加载：压缩首轮 token

连接多个 MCP 服务器时，默认在启动时注册**所有工具 schema**，会占用大量首轮 prompt token。

启用方式二选一：`mcp.lazyLoad: true` 或环境变量 `QODER_MCP_LAZY=1`。

启用后 CLI 只暴露三个 meta 工具——`mcp_list` / `mcp_get` / `mcp_call`——按需加载实际工具。这是 MCP 服务器数量多时**唯一有效的 token 优化手段**。

### 权限与安全

MCP 工具名格式：

```text
mcp__<server>__<tool>
```

```json
{
  "permissions": {
    "allow": ["mcp__context7__*"],
    "deny": []
  }
}
```

默认模式下调用 MCP 工具通常会请求确认；`auto` 与 `bypass_permissions` 模式除外。可批准单个工具、批准某服务器下全部工具，或写成持久化规则。判定顺序见 [[cli-permission-model]]。

启动期的服务器级收窄手段：

| 手段 | 作用 |
| --- | --- |
| `--allowed-mcp-server-names` | 限制仅加载指定名称的服务器 |
| `--strict-mcp-config` | 严格模式，**仅加载 `--mcp-config` 指定文件中的服务器** |
| `mcp.allowed` / `mcp.excluded` | 配置中控制允许/排除的服务器列表 |

### 管理命令

```shell
qoder mcp add playwright -- npx -y @playwright/mcp@latest   # 添加 stdio 服务
qoder mcp add <name> -t sse <url>                           # 指定传输类型
qoder mcp add <name> -s user -- <command>                   # 指定作用域
qoder mcp list                                              # 列出已配置服务
qoder mcp remove playwright                                 # 移除服务
```

TUI 内：`/mcp` 查看已连接服务器列表与状态；`/mcp reload`（别名 `/mcp refresh`）重新发现服务器与工具。

**stdio 服务随 CLI 自动启动**。新会话启动时自动发现；CLI 已在运行时改了配置必须 `/mcp reload`。

常用服务：

```shell
qoder mcp add context7 -- npx -y @upstash/context7-mcp@latest
qoder mcp add deepwiki -- npx -y mcp-deepwiki@latest
qoder mcp add chrome-devtools -- npx chrome-devtools-mcp@latest
```

### MCP 工具不可用的排查顺序

| 步骤 | 检查 |
| --- | --- |
| 1 | `qoder mcp list` 确认服务已配置 |
| 2 | CLI 已在运行且刚改过配置 → `/mcp reload` |
| 3 | `--` 后面的命令能否在终端直接跑通 |
| 4 | 基于 `npx` 的服务 → 确认 Node.js 与网络访问可用 |
| 5 | 项目级服务器 → 是否**未批准**（`enabledProjectMcpServers` 白名单） |
| 6 | 已连接但工具调用被阻止 → 检查权限提示，不是连接问题 |

第 5 条是最容易漏的：`qoder mcp list` 会显示已配置，但未批准的项目级服务器工具不会注册。

## 交叉引用

- [[cli-permission-model]] — 工具调用的三分判定与决策顺序
- [[cli-hook-system]] — `PreToolUse` / `PostToolUse` 拦截工具调用
- [[cli-subagent]] — Subagent 的 `tools` / `disallowedTools` / `mcpServers` 字段
- [[cli-skill]] — Bundled Skills 的加载与触发
- [[cli-plugin]] — 插件通过 `.mcp.json` 声明 MCP 服务器
- [[cli-task-tracker]] — `/tasks` 查看后台 Shell 与 Subagent
- [[cli-session]] — 会话级工具集合的确定方式
- [[cli-config-scope]] — settings 层级与目录信任机制
- [[cli-command-system]] — `/tools` `/mcp` 等斜杠命令
- [[cli-loop-system]] — `loop` Bundled Skill
- [[sdk-overview]] — `sdk` 传输类型的使用场景
- [[cli-reference-index]] — MCP 配置字段速查

## 来源

- raw/qodercli/tools.md [official-docs]
- raw/qodercli/mcp-servers.md [official-docs]
- raw/qodercli/mcp-reference.md [official-docs]
- raw/qodercli/builtins-reference.md [official-docs]
- raw/qodercli/built-ins.md [official-docs]
