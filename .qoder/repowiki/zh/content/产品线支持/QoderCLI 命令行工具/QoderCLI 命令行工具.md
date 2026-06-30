# QoderCLI 命令行工具

<cite>
**本文引用的文件**
- [raw/qodercli/using-cli.md](file://raw/qodercli/using-cli.md)
- [raw/qodercli/quick-start.md](file://raw/qodercli/quick-start.md)
- [raw/qodercli/command.md](file://raw/qodercli/command.md)
- [raw/qodercli/hooks.md](file://raw/qodercli/hooks.md)
- [raw/qodercli/plugins.md](file://raw/qodercli/plugins.md)
- [raw/qodercli/mcp-servers.md](file://raw/qodercli/mcp-servers.md)
- [raw/qodercli/model.md](file://raw/qodercli/model.md)
- [raw/qodercli/permissions.md](file://raw/qodercli/permissions.md)
- [raw/qodercli/skills.md](file://raw/qodercli/skills.md)
- [raw/qodercli/tools.md](file://raw/qodercli/tools.md)
- [raw/qodercli/remote-control.md](file://raw/qodercli/remote-control.md)
- [wiki/qodercli/concepts/cli-command-system.md](file://wiki/qodercli/concepts/cli-command-system.md)
- [wiki/qodercli/concepts/cli-hook-system.md](file://wiki/qodercli/concepts/cli-hook-system.md)
- [wiki/qodercli/concepts/cli-memory-system.md](file://wiki/qodercli/concepts/cli-memory-system.md)
- [wiki/qodercli/concepts/cli-permission-model.md](file://wiki/qodercli/concepts/cli-permission-model.md)
- [wiki/qodercli/concepts/cli-tool-mcp.md](file://wiki/qodercli/concepts/cli-tool-mcp.md)
</cite>

## 目录
1. [简介](#简介)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖关系分析](#依赖关系分析)
7. [性能考虑](#性能考虑)
8. [故障排查指南](#故障排查指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
QoderCLI 是一款面向开发者与研究者的命令行智能助手，提供交互式 TUI 模式、Headless 批处理、插件生态、MCP 服务器集成、权限与钩子系统、模型与记忆管理以及远程控制能力。本文档系统梳理命令系统、钩子机制、内存系统与权限模型，并给出插件开发、MCP 服务器配置、模型管理与远程控制的实操指南。

## 项目结构
本仓库包含官方“原始文档”与 Wiki“概念文档”，二者互补：
- 原始文档侧重 CLI 使用、命令、钩子、插件、MCP、模型、权限、技能、工具、远程控制等“操作手册”
- 概念文档提供命令系统、钩子系统、记忆系统、权限模型、工具与 MCP 集成等“原理与架构说明”

```mermaid
graph TB
subgraph "原始文档(raw)"
R1["using-cli.md<br/>使用 CLI"]
R2["quick-start.md<br/>快速上手"]
R3["command.md<br/>命令"]
R4["hooks.md<br/>钩子"]
R5["plugins.md<br/>插件"]
R6["mcp-servers.md<br/>MCP 服务"]
R7["model.md<br/>模型"]
R8["permissions.md<br/>权限"]
R9["skills.md<br/>Skills"]
R10["tools.md<br/>工具"]
R11["remote-control.md<br/>远程控制"]
end
subgraph "概念文档(wiki)"
W1["cli-command-system.md<br/>命令系统"]
W2["cli-hook-system.md<br/>钩子系统"]
W3["cli-memory-system.md<br/>记忆系统"]
W4["cli-permission-model.md<br/>权限模型"]
W5["cli-tool-mcp.md<br/>工具与 MCP 集成"]
end
R1 --- R3
R1 --- R4
R1 --- R6
R1 --- R7
R1 --- R8
R1 --- R9
R1 --- R10
R1 --- R11
W1 --- W2
W1 --- W3
W1 --- W4
W1 --- W5
```

**图表来源**
- [raw/qodercli/using-cli.md:1-57](file://raw/qodercli/using-cli.md#L1-L57)
- [raw/qodercli/command.md:1-76](file://raw/qodercli/command.md#L1-L76)
- [raw/qodercli/hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)
- [raw/qodercli/mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [raw/qodercli/model.md:1-50](file://raw/qodercli/model.md#L1-L50)
- [raw/qodercli/permissions.md:1-56](file://raw/qodercli/permissions.md#L1-L56)
- [raw/qodercli/skills.md:1-60](file://raw/qodercli/skills.md#L1-L60)
- [raw/qodercli/tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)
- [raw/qodercli/remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)
- [wiki/qodercli/concepts/cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [wiki/qodercli/concepts/cli-hook-system.md:1-210](file://wiki/qodercli/concepts/cli-hook-system.md#L1-L210)
- [wiki/qodercli/concepts/cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [wiki/qodercli/concepts/cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [wiki/qodercli/concepts/cli-tool-mcp.md:1-78](file://wiki/qodercli/concepts/cli-tool-mcp.md#L1-L78)

**章节来源**
- [raw/qodercli/using-cli.md:1-57](file://raw/qodercli/using-cli.md#L1-L57)
- [raw/qodercli/quick-start.md:1-41](file://raw/qodercli/quick-start.md#L1-L41)
- [wiki/qodercli/concepts/cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)

## 核心组件
- 命令系统：以“/”前缀触发，分为 TUI 命令、Skill 命令与自定义命令，支持 Headless 使用
- 钩子系统：在 30 个生命周期事件点注入自定义逻辑，支持 5 种 Handler 类型
- 权限模型：五种权限模式与规则语法，控制工具调用的自动化与安全边界
- 记忆系统：AGENTS.md 与自动记忆双轨，实现跨会话知识持久化
- 工具与 MCP：内置工具与 MCP 工具统一经权限系统与钩子系统
- 插件生态：将命令、子代理、Skill、Hook、MCP 服务打包，便于安装与共享
- 远程控制：手机/网页远程监听与决策，或守护进程模式

**章节来源**
- [raw/qodercli/command.md:1-76](file://raw/qodercli/command.md#L1-L76)
- [raw/qodercli/hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)
- [raw/qodercli/permissions.md:1-56](file://raw/qodercli/permissions.md#L1-L56)
- [wiki/qodercli/concepts/cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [raw/qodercli/tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)
- [raw/qodercli/plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)
- [raw/qodercli/remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)

## 架构总览
下图展示了 CLI 的核心模块及其交互关系：命令触发 → 权限与钩子决策 → 工具执行（内置/外部 MCP）→ 记忆与输出。

```mermaid
graph TB
CMD["命令系统<br/>/命令触发"]
PERM["权限模型<br/>模式+规则"]
HOOK["钩子系统<br/>30 事件 × 5 Handler"]
TOOL["工具层<br/>内置工具 + MCP 工具"]
MEM["记忆系统<br/>AGENTS.md + 自动记忆"]
OUT["输出/远程控制<br/>TUI/Headless/远程"]
CMD --> PERM
CMD --> HOOK
PERM --> TOOL
HOOK --> TOOL
TOOL --> MEM
TOOL --> OUT
CMD --> OUT
```

**图表来源**
- [wiki/qodercli/concepts/cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [wiki/qodercli/concepts/cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [wiki/qodercli/concepts/cli-hook-system.md:1-210](file://wiki/qodercli/concepts/cli-hook-system.md#L1-L210)
- [wiki/qodercli/concepts/cli-tool-mcp.md:1-78](file://wiki/qodercli/concepts/cli-tool-mcp.md#L1-L78)
- [wiki/qodercli/concepts/cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)

## 详细组件分析

### 命令系统
- 触发方式：以“/”前缀触发，支持 TUI 交互、Skill 执行与自定义 Prompt 命令
- 命令覆盖：与 Claude Code 高度同构，实测包含 40+ 命令（TUI 22 + Skill 8 + 待安装 12）
- 自定义命令：以 .md 配置文件形式注册，支持项目级与用户级优先级
- Headless 使用：通过 -p 参数直接执行命令，适合自动化脚本

```mermaid
sequenceDiagram
participant U as "用户"
participant CLI as "QoderCLI"
participant PERM as "权限系统"
participant H as "钩子"
participant T as "工具层"
U->>CLI : "/命令 [参数]"
CLI->>PERM : 解析权限模式/规则
PERM-->>CLI : 允许/询问/拒绝
CLI->>H : 触发相关事件(如 UserPromptExpansion)
H-->>CLI : 决策(放行/确认/阻止)
CLI->>T : 执行工具(内置/MCP)
T-->>CLI : 结果/输出
CLI-->>U : 响应/展示
```

**图表来源**
- [wiki/qodercli/concepts/cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [raw/qodercli/command.md:1-76](file://raw/qodercli/command.md#L1-L76)
- [raw/qodercli/using-cli.md:1-57](file://raw/qodercli/using-cli.md#L1-L57)

**章节来源**
- [wiki/qodercli/concepts/cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [raw/qodercli/command.md:1-76](file://raw/qodercli/command.md#L1-L76)
- [raw/qodercli/using-cli.md:1-57](file://raw/qodercli/using-cli.md#L1-L57)

### 钩子系统
- 事件类型：会话级、轮次级、工具级、子代理/任务级、上下文/配置级、文件/环境/工作树、MCP/展示/通知等，共 30 种
- Handler 类型：command、http、mcp_tool、prompt、agent，分别用于 Shell、HTTP、MCP 工具、LLM 判断与子代理验证
- 配置来源：用户级、项目级、本地项目级三处合并执行
- 决策输入/输出：stdin JSON 输入，stdout JSON + 退出码输出；PreToolUse 可阻止执行（退出码 2）

```mermaid
flowchart TD
S["事件触发"] --> M["匹配器匹配<br/>工具名/命令名/正则"]
M --> H1["command: Shell"]
M --> H2["http: HTTP POST"]
M --> H3["mcp_tool: MCP 工具"]
M --> H4["prompt: LLM 判断"]
M --> H5["agent: 子代理验证"]
H1 --> DEC["决策: allow/ask/deny"]
H2 --> DEC
H3 --> DEC
H4 --> DEC
H5 --> DEC
DEC --> EXEC{"是否执行"}
EXEC --> |allow| CONT["继续执行"]
EXEC --> |ask| CONF["弹窗/等待确认"]
EXEC --> |deny| STOP["阻止执行"]
```

**图表来源**
- [wiki/qodercli/concepts/cli-hook-system.md:1-210](file://wiki/qodercli/concepts/cli-hook-system.md#L1-L210)
- [raw/qodercli/hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)

**章节来源**
- [wiki/qodercli/concepts/cli-hook-system.md:1-210](file://wiki/qodercli/concepts/cli-hook-system.md#L1-L210)
- [raw/qodercli/hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)

### 权限模型
- 权限模式：default、accept_edits、auto、bypass_permissions(YOLO)、dont_ask
- 决策顺序：deny 规则 → 工具安全检查 → ask 规则 → allow 规则/模式自动允许 → 最终 ask
- 规则语法：支持通配符与 Bash 参数模式匹配，配置位于用户级/项目级/本地项目级 settings.json

```mermaid
flowchart TD
A["收到工具调用"] --> D1["检查 deny 规则"]
D1 --> |命中| DENY["拒绝"]
D1 --> |未命中| SEC["工具安全检查"]
SEC --> ASK["检查 ask 规则"]
ASK --> |命中| CONF["弹窗/确认(Hooks 决策)"]
ASK --> |未命中| MODE["模式自动允许"]
MODE --> ALLOW["允许执行"]
```

**图表来源**
- [wiki/qodercli/concepts/cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [raw/qodercli/permissions.md:1-56](file://raw/qodercli/permissions.md#L1-L56)

**章节来源**
- [wiki/qodercli/concepts/cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [raw/qodercli/permissions.md:1-56](file://raw/qodercli/permissions.md#L1-L56)

### 记忆系统
- AGENTS.md：用户/团队维护的持久指令，支持 @path 引入与向上查找，可信工作区加载
- 自动记忆：CLI 自动保存的 Markdown 文件，支持用户级与项目级索引，四类内容（user/feedback/project/reference）
- 管理入口：/memory、/memory manage、/init、自然语言“记住...”“忘记...”

```mermaid
graph LR
A["AGENTS.md<br/>用户/项目/本地"] --> L["加载逻辑<br/>向上查找/可信工作区"]
AM["自动记忆<br/>MEMORY.md + 主题文件"] --> IDX["索引文件<br/>用户/项目"]
L --> CTX["会话上下文"]
IDX --> CTX
CTX --> OUT["输出/后续决策"]
```

**图表来源**
- [wiki/qodercli/concepts/cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [raw/qodercli/using-cli.md:49-57](file://raw/qodercli/using-cli.md#L49-L57)

**章节来源**
- [wiki/qodercli/concepts/cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [raw/qodercli/using-cli.md:49-57](file://raw/qodercli/using-cli.md#L49-L57)

### 工具与 MCP 集成
- 内置工具：搜索与探索、读取上下文、编辑文件、执行命令、管理上下文、分派与自动化、MCP 工具
- MCP 服务：stdio/sse/http/ws 四种传输，支持 user/local/project 作用域配置
- 权限控制：MCP 工具名格式为 mcp__<server>__<tool>，可按服务器/工具粒度授权

```mermaid
sequenceDiagram
participant CLI as "QoderCLI"
participant PERM as "权限系统"
participant H as "钩子"
participant MCP as "MCP 服务器"
CLI->>PERM : 请求使用 mcp__server__tool
PERM-->>CLI : 允许/拒绝
CLI->>H : PreToolUse
H-->>CLI : 决策
CLI->>MCP : 调用工具
MCP-->>CLI : 返回结果
CLI->>H : PostToolUse
H-->>CLI : 结束
```

**图表来源**
- [wiki/qodercli/concepts/cli-tool-mcp.md:1-78](file://wiki/qodercli/concepts/cli-tool-mcp.md#L1-L78)
- [raw/qodercli/mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [raw/qodercli/tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)

**章节来源**
- [wiki/qodercli/concepts/cli-tool-mcp.md:1-78](file://wiki/qodercli/concepts/cli-tool-mcp.md#L1-L78)
- [raw/qodercli/mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [raw/qodercli/tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)

### 插件开发与管理
- 目录结构：commands/、agents/、skills/、hooks/、output-styles/、bin/、.mcp.json、.qoder-plugin/plugin.json
- 安装方式：本地目录、npm 包、GitHub 仓库
- 管理命令：list、enable、disable、remove；TUI 中 /plugins 与 /plugins reload
- 优先级：项目级 > 用户级 > Plugin > 内置

**章节来源**
- [raw/qodercli/plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)

### 模型管理
- 模型分级：Auto、Ultimate、Performance、Efficient、Lite
- 新模型：Qwen3.7-Max/Plus、DeepSeek-V4-Pro/Flash、GLM-5.2、Kimi-K2.7-Code、MiniMax-M3
- 自定义模型：支持多家供应商
- 参数：上下文窗口、思考强度、Fast 模式
- 切换方式：TUI /model、命令行参数、列出可用、添加自定义

**章节来源**
- [raw/qodercli/model.md:1-50](file://raw/qodercli/model.md#L1-L50)

### 远程控制
- 两种模式：远程控制模式（已有会话监听）、守护进程模式（后台常驻）
- 功能：实时查看状态、对需审批操作进行交互、移动端发送新任务
- 与 Cloud Mode 区别：前者本地执行、后者云端执行

**章节来源**
- [raw/qodercli/remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)

## 依赖关系分析
- 命令系统依赖权限模型与钩子系统进行前置校验与后置处理
- 工具层（内置/MCP）统一接入权限与钩子，确保安全与可观测
- 记忆系统为上下文提供持久化支撑，不强制策略，配合权限与钩子共同影响行为
- 插件生态通过 manifest 与目录结构扩展命令、Skill、Hook、MCP 服务

```mermaid
graph TB
CMD["命令系统"] --> PERM["权限模型"]
CMD --> HOOK["钩子系统"]
PERM --> TOOL["工具层"]
HOOK --> TOOL
TOOL --> MEM["记忆系统"]
PLG["插件生态"] --> CMD
PLG --> HOOK
PLG --> TOOL
PLG --> MEM
```

**图表来源**
- [wiki/qodercli/concepts/cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [wiki/qodercli/concepts/cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [wiki/qodercli/concepts/cli-hook-system.md:1-210](file://wiki/qodercli/concepts/cli-hook-system.md#L1-L210)
- [wiki/qodercli/concepts/cli-tool-mcp.md:1-78](file://wiki/qodercli/concepts/cli-tool-mcp.md#L1-L78)
- [wiki/qodercli/concepts/cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [raw/qodercli/plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)

**章节来源**
- [wiki/qodercli/concepts/cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [wiki/qodercli/concepts/cli-hook-system.md:1-210](file://wiki/qodercli/concepts/cli-hook-system.md#L1-L210)
- [wiki/qodercli/concepts/cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [wiki/qodercli/concepts/cli-tool-mcp.md:1-78](file://wiki/qodercli/concepts/cli-tool-mcp.md#L1-L78)
- [wiki/qodercli/concepts/cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [raw/qodercli/plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)

## 性能考虑
- 工具使用控制：通过 --tools、--allowed-tools、--disallowed-tools 限制会话可见工具集，减少不必要的上下文与 API 调用
- 模型参数：合理选择上下文窗口与思考强度，在精度与成本之间平衡
- 钩子异步：command handler 支持 async 与 asyncRewake，避免阻塞主流程
- 记忆管理：仅在必要时启用自动记忆，避免过多索引文件影响加载性能

[本节为通用指导，无需具体文件分析]

## 故障排查指南
- 权限相关
  - 现象：工具调用被拒绝或频繁弹窗
  - 排查：检查权限模式与 settings.json 中 allow/deny/ask 规则；必要时使用 --yolo 跳过权限检查定位问题
- 钩子相关
  - 现象：PreToolUse 阻止执行或需要确认
  - 排查：检查 command handler 退出码与 stdout 决策；核对 matcher 与 timeout 设置
- MCP 相关
  - 现象：MCP 工具不可用或权限不足
  - 排查：确认服务已添加且传输类型正确；检查 mcp__<server>__<tool> 授权
- 记忆相关
  - 现象：跨会话上下文缺失
  - 排查：确认 AGENTS.md 路径与 @import 是否正确；检查自动记忆开关与索引文件大小

**章节来源**
- [raw/qodercli/permissions.md:1-56](file://raw/qodercli/permissions.md#L1-L56)
- [raw/qodercli/hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)
- [raw/qodercli/mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [wiki/qodercli/concepts/cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)

## 结论
QoderCLI 通过命令系统、权限模型、钩子系统、记忆系统与 MCP 集成，构建了可扩展、可审计、可远程的智能开发工作流。建议在团队中统一权限策略与钩子规则，结合插件生态与模型参数优化，实现安全高效的自动化与协作。

[本节为总结性内容，无需具体文件分析]

## 附录

### 常用命令与参数速查
- 启动与模式
  - qodercli：进入 TUI
  - qodercli -p "<prompt>"：Headless 执行
  - qodercli --worktree [name]：在独立 Git worktree 启动
- 权限与工具
  - --permission-mode <mode>：指定权限模式
  - --yolo：跳过权限检查
  - --allowed-tools/--disallowed-tools：限制工具
- 模型与记忆
  - --model/--reasoning-effort/--context-window：模型参数
  - QODER_MEMORY=1 qodercli：启用自动记忆
- 远程控制
  - /remote-control、/remote-control stop、/remote-control status
  - qodercli remote-control：守护进程模式

**章节来源**
- [raw/qodercli/using-cli.md:18-57](file://raw/qodercli/using-cli.md#L18-L57)
- [raw/qodercli/model.md:44-50](file://raw/qodercli/model.md#L44-L50)
- [raw/qodercli/remote-control.md:13-49](file://raw/qodercli/remote-control.md#L13-L49)

### 配置示例要点
- 权限规则（settings.json）
  - permissions.allow/deny/ask：工具名与参数模式匹配
- 钩子配置（settings.json）
  - hooks.<Event>：事件数组，每项含 matcher 与 hooks 列表
  - Handler 字段：type/if/timeout/statusMessage/once/args 等
- MCP 服务（settings.local.json 或 .mcp.json）
  - 服务名、传输类型、端点、作用域 user/local/project

**章节来源**
- [raw/qodercli/permissions.md:37-56](file://raw/qodercli/permissions.md#L37-L56)
- [raw/qodercli/hooks.md:27-46](file://raw/qodercli/hooks.md#L27-L46)
- [raw/qodercli/mcp-servers.md:22-35](file://raw/qodercli/mcp-servers.md#L22-L35)

### 开发最佳实践
- 团队规范
  - 在项目级 settings.json 设定默认权限与钩子规则
  - 使用 AGENTS.md 明确团队约定与最佳实践
- 安全加固
  - PreToolUse 使用 command/http/prompt/agent 多层校验
  - MCP 工具按最小权限原则授权
- 可观测性
  - 为关键事件配置通知与日志记录
  - 使用 async 异步处理不影响主流程的任务

[本节为通用指导，无需具体文件分析]