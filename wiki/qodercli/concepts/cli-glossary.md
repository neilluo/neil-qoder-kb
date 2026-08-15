# CLI Glossary — 官方术语表与用词校准基准

> Qoder CLI 官方术语表的完整收录，同时作为本知识库 `qodercli/` 命名空间的**用词校准基准**：命令名是 `qoder`，`qodercli` 只是 npm 包名与文档路径。

## 概述

这一页有两个用途：

1. **查词**——按主题分组的术语对照
2. **校准**——本库任何页面出现与此表冲突的用词，以此表为准

最容易错的三条：

| 正确 | 错误 | 说明 |
| --- | --- | --- |
| **`qoder`** | `qodercli` | **终端输入的命令名是 `qoder`**。`qodercli` 是 npm 包名与旧文档路径，不是命令 |
| **Qoder CLI** | Qoder Cli / qoder cli | 产品完整名称 |
| **Subagent** | Sub-Agent / 子 Agent（混用） | 官方写作 Subagent，中文「子代理」 |

## 详细内容

### 产品与品牌

| 术语 | 说明 |
| --- | --- |
| Qoder | 面向海外用户的 AI-Native CLI 品牌 |
| Qoder CLI | 产品完整名称 |
| `qoder` | **用户在终端输入的命令名** |

### 通用技术术语

| 术语 | 说明 |
| --- | --- |
| Terminal | 终端，用户与 CLI 交互的文本界面环境 |
| 子命令（Subcommand） | `qoder` 后跟的操作词，如 `login`、`commit` |
| 标志（Flag） | 命令行参数，如 `--model`、`--resume` |
| 环境变量 | 通过 `QODER_` 前缀的系统变量配置 CLI 行为 |
| TUI | Text User Interface，终端中的富交互界面 |
| Headless Mode | 无界面模式，适用 CI/CD 等非交互环境，**不弹出确认提示** |
| Sandbox | 沙箱，隔离执行环境，限制命令的文件系统与网络访问 |

### 认证

| 术语 | 说明 |
| --- | --- |
| Browser Login | 推荐的登录方式，通过浏览器完成 OAuth 认证 |
| Qoder PAT | 个人访问令牌（Personal Access Token），适用 CI/CD 或无浏览器环境 |

详见 [[cli-authentication]]。

### 模型

| 术语 | 说明 |
| --- | --- |
| Model Key | 模型的唯一标识 |
| BYOK | Bring Your Own Key，用户自备 API Key 使用自定义模型 |
| Default Models | 默认提供的分级模型：**Lite / Efficient / Auto / Performance / Ultimate**（5 档） |
| Custom Models | 支持自带 API Key 的自定义模型 |
| Thinking Efforts | 思考深度：**low / medium / high / xhigh / max** |
| Fast Mode | 部分模型提供的快速模式，优先响应速度（`/fast`） |
| Context Window | 模型一次能处理的上下文大小 |

注意 Thinking Efforts 官方术语表列了 **5 档**（含 `xhigh` / `max`），而 `settings-reference.md` 的 `model.reasoningEffort` 只举例 `low` / `medium` / `high`。以术语表为全集，见 [[cli-model]]。

### Agent 与会话

| 术语 | 说明 |
| --- | --- |
| Agent | 执行任务的 AI 助手实例 |
| Subagent | 主 Agent 派生的独立执行单元，用于并行处理子任务 |
| Session | 一次完整的交互会话 |
| Memory | Agent 跨会话记住的持久化信息 |
| Memory File | 用户级 `~/.qoder/AGENTS.md`、项目级 `AGENTS.md` 与 `AGENTS.local.md`、`.qoder/rules/` 下的规则文件 |
| Worktree | Git 工作树隔离，让 Agent 在独立分支上工作而不影响主目录 |
| Compaction | 对话过长时自动压缩历史消息以保持在上下文窗口内 |
| Plan Mode | 先制定方案、用户确认后再执行的工作模式 |
| Goal Mode | 围绕指定目标持续执行的工作模式 |
| Dynamic Workflow | 动态工作流，用 **JavaScript** 脚本编排多个子 Agent 的后台任务 |

`AGENTS.local.md` 是术语表里才明确列出的第三种记忆文件，见 [[cli-memory-system]]。

### 工具

| 术语 | 说明 |
| --- | --- |
| Tool | Agent 可调用的能力单元 |
| MCP | Model Context Protocol，工具扩展协议 |
| MCP Server | 实现 MCP 协议的服务器 |
| RepoWiki | **`qoder wiki`** 命令，为仓库生成结构化 Wiki 文档 |

### 权限系统

| 术语 | 说明 |
| --- | --- |
| Workspace Directory | CLI 启动时的所在目录 |
| Additional Directory | 通过 `--add-dir` 或 `/add-dir` 为当前会话添加的额外信任目录 |
| Permission Mode | 权限模式，设置工具执行前的确认原则 |
| Default Mode | 标准模式：安全读取与内部动作自动执行，敏感操作逐个确认 |
| Auto-accept Edits Mode | 自动批准文件编辑，**Shell 命令仍需确认** |
| Auto Mode | AI 自动判断安全操作并批准 |
| Don't Ask Mode | **拒绝**所有需要确认的操作 |
| YOLO Mode | 绕过权限，自动批准所有操作 |

**术语表只列了 5 个模式**（Default / Auto-accept Edits / Auto / Don't Ask / YOLO），**未把 Plan 列为权限模式**——这与 `plan-mode.md` 的"Plan 是工作状态不是权限模式"一致，而 `settings-reference.md` 的 `general.defaultPermissionMode` 枚举里却含 `plan`（6 值）。差异说明见 [[cli-permission-model]] 与 [[cli-plan-mode]]。

注意 **Don't Ask 是"拒绝"而不是"静默批准"**——名字容易误解成后者。

### 插件与扩展

| 术语 | 说明 |
| --- | --- |
| Plugin | 可安装的扩展包，为 CLI 添加新的 Skill、Hook 或 MCP Server |
| Plugin Marketplace | 插件市场 |
| Slash Command | 以 `/` 开头的会话内快捷命令 |
| Skill | 可复用的专业能力模板，通过 `/技能名` 调用 |
| 条件 Skill | **仅在特定文件路径匹配时激活**的 Skill |
| Hook | 在特定事件发生时自动执行的自定义逻辑 |
| Hook Type | Hook 的执行方式，支持 Shell 命令、HTTP 请求、Prompt 注入等 |
| Hook Event | 触发 Hook 的时机 |

术语表对 Hook Type 用了"等"字未穷举；`hooks-reference.md` 明确 4 种（command / http / prompt / agent），本地实测 5 种。对账见 [[cli-hook-system]]。

### 配置文件

| 术语 | 路径 | 范围 |
| --- | --- | --- |
| User Settings | `~/.qoder/settings.json` | 所有项目 |
| Project Settings | `.qoder/settings.json` | 随代码仓库共享 |
| Project Local Settings | `.qoder/settings.local.json` | 仅本机 |

详见 [[cli-config-scope]]。

### 计费与额度

| 术语 | 说明 |
| --- | --- |
| Credits | 计费单位 |
| Plan | 账号当前套餐 |
| Plan Tier | 订阅层级：**Community、Pro、Teams** |
| Quota | 额度配额，含已用 / 剩余 / 总量 |
| **Price Factor** | **不同模型消耗 Credits 的倍率** |
| Add-on Credits | 附加额度包，套餐额度之外单独购买 |
| Org Resource Package | 组织资源包，团队 / 组织统一分配的额度资源 |

**Price Factor 是理解"同样的任务为什么消耗差这么多"的关键概念**，只在术语表里出现。选模型时它比上下文窗口更影响成本，见 [[cli-model]] 与 [[cli-insights-usage]]。

### 集成相关

| 术语 | 说明 |
| --- | --- |
| ACP | Agent Client Protocol，CLI 与 IDE 之间的通信协议 |
| SDK | CLI 提供的开发库，支持三方集成 |
| Cloud Mode | `--remote` 云端执行模式，任务托管在云端虚拟机中运行 |
| Remote Control | 通过手机 / Web 实时掌控本地运行的 Agent，在关键节点远程决策 |

见 [[cli-cloud-remote]]。

### 本库用词约定（基于上表校准）

| 场合 | 用词 |
| --- | --- |
| 命令示例 | `qoder`（**不写 `qodercli`**） |
| 指代产品 | Qoder CLI |
| npm 包 / 文档路径 / 本库命名空间目录 | `qodercli`（保留，这是它的正确用法） |
| 权限模式取值 | 用配置枚举值写法：`default` / `accept_edits` / `auto` / `dont_ask` / `bypass_permissions`（YOLO） |
| 子代理 | Subagent |
| 沙箱后端 | 用官方后端名：`sandbox-exec` / `docker` / `podman` / `runsc` / `lxc` / `windows-native` |

## 交叉引用

- [[cli-model]] — Thinking Efforts 5 档、Price Factor 与 5 档默认模型
- [[cli-permission-model]] — 术语表 5 模式 vs 配置枚举 6 值（含 `plan`）的差异
- [[cli-plan-mode]] — Plan 是工作状态而非权限模式
- [[cli-hook-system]] — Hook Type / Hook Event 的三方清单对账
- [[cli-memory-system]] — 三类 Memory File 含 `AGENTS.local.md`
- [[cli-config-scope]] — 三层 settings 的正式术语
- [[cli-insights-usage]] — Credits、Quota、Add-on、Org Resource Package
- [[cli-authentication]] — Browser Login 与 Qoder PAT
- [[cli-cloud-remote]] — ACP / Cloud Mode / Remote Control
- [[cli-reference-index]] — 术语对应的具体配置项与命令速查

## 来源

- raw/qodercli/glossary.md [official-docs] 2026-08-15
- raw/qodercli/settings-reference.md [official-docs] 2026-08-15
- raw/qodercli/plan-mode.md [official-docs] 2026-08-15
