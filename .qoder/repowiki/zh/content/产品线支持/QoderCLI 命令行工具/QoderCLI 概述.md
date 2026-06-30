# QoderCLI 概述

<cite>
**本文档引用的文件**
- [quick-start.md](file://raw/qodercli/quick-start.md)
- [using-cli.md](file://raw/qodercli/using-cli.md)
- [cli-quickstart.md](file://wiki/qodercli/guides/cli-quickstart.md)
- [cli-command-system.md](file://wiki/qodercli/concepts/cli-command-system.md)
- [cli-model.md](file://wiki/qodercli/entities/cli-model.md)
- [skills.md](file://raw/qodercli/skills.md)
- [tools.md](file://raw/qodercli/tools.md)
- [plugins.md](file://raw/qodercli/plugins.md)
- [cli-memory-system.md](file://wiki/qodercli/concepts/cli-memory-system.md)
- [cli-permission-model.md](file://wiki/qodercli/concepts/cli-permission-model.md)
- [remote-control.md](file://raw/qodercli/remote-control.md)
- [mcp-servers.md](file://raw/qodercli/mcp-servers.md)
- [acp.md](file://raw/qodercli/acp.md)
- [hooks.md](file://raw/qodercli/hooks.md)
- [index.md](file://wiki/index.md)
</cite>

## 目录
1. [简介](#简介)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖关系分析](#依赖关系分析)
7. [性能考虑](#性能考虑)
8. [故障排除指南](#故障排除指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
QoderCLI 是 Qoder 生态系统中的终端 AI 编程代理工具，支持 macOS、Linux、Windows（Windows Terminal），并覆盖 arm64、amd64 架构。它提供交互式 TUI 模式与非交互式 Print 模式，支持模型选择、权限控制、工具与 MCP 集成、记忆系统、插件与技能扩展、远程控制以及 ACP 协议对接等多种能力，帮助开发者在本地终端高效完成代码编写、分析、审查与自动化任务。

## 项目结构
QoderCLI 的知识与文档分布在两套体系中：
- 原始文档（raw/qodercli/*）：官方文档风格，侧重功能说明与使用指引
- Wiki（wiki/qodercli/*）：概念与实体化的知识图谱，强调跨模块关系与深度理解

```mermaid
graph TB
subgraph "原始文档(raw)"
RS["quick-start.md<br/>安装/登录/升级/登出"]
UC["using-cli.md<br/>TUI/Print/Worktree/记忆"]
SK["skills.md<br/>技能系统"]
TL["tools.md<br/>工具分类与控制"]
PL["plugins.md<br/>插件系统"]
RC["remote-control.md<br/>远程控制"]
MC["mcp-servers.md<br/>MCP 服务"]
AC["acp.md<br/>ACP 协议"]
HK["hooks.md<br/>钩子系统"]
end
subgraph "Wiki 概念与实体(wiki)"
CS["cli-command-system.md<br/>命令系统"]
CM["cli-model.md<br/>模型系统"]
MS["cli-memory-system.md<br/>记忆系统"]
PM["cli-permission-model.md<br/>权限模型"]
IDX["index.md<br/>产品体系索引"]
end
RS --> UC
UC --> CS
CS --> CM
CS --> MS
CS --> PM
CS --> SK
CS --> TL
CS --> PL
CS --> RC
CS --> MC
CS --> AC
CS --> HK
IDX --> CS
```

**图表来源**
- [quick-start.md:1-41](file://raw/qodercli/quick-start.md#L1-L41)
- [using-cli.md:1-57](file://raw/qodercli/using-cli.md#L1-L57)
- [cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [cli-model.md:1-60](file://wiki/qodercli/entities/cli-model.md#L1-L60)
- [cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [skills.md:1-60](file://raw/qodercli/skills.md#L1-L60)
- [tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)
- [plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)
- [remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)
- [mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [acp.md:1-63](file://raw/qodercli/acp.md#L1-L63)
- [hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)
- [index.md:64-91](file://wiki/index.md#L64-L91)

**章节来源**
- [quick-start.md:1-41](file://raw/qodercli/quick-start.md#L1-L41)
- [using-cli.md:1-57](file://raw/qodercli/using-cli.md#L1-L57)
- [cli-quickstart.md:1-76](file://wiki/qodercli/guides/cli-quickstart.md#L1-L76)
- [index.md:64-91](file://wiki/index.md#L64-L91)

## 核心组件
- 命令系统：通过“/”前缀触发的内置与自定义命令，覆盖 TUI、Skill 与自定义三类执行模式，支持 headless 使用
- 模型系统：分级模型（智能路由）、前沿模型（指定模型）、自定义模型（第三方 API Key），支持上下文窗口与思考强度等参数
- 权限模型：五种权限模式与规则语法，控制工具调用的自动化程度与安全边界
- 记忆系统：AGENTS.md 与自动记忆双轨机制，实现跨会话知识持久化
- 工具与 MCP：内置工具与 MCP 协议集成，支持多种传输类型与权限控制
- 技能系统：将领域专业知识封装为可复用能力，支持 AI 辅助创建与安装
- 插件系统：打包命令、子 Agent、Skill、Hook、MCP server 等扩展能力
- 远程控制：本地会话远程监听与守护进程模式，配合 Web 端实时掌控
- ACP 协议：客户端与 Agent 之间的协议，支持 IDE 集成
- 钩子系统：在关键节点介入执行流，支持 30 种事件与 5 种 Handler 类型

**章节来源**
- [cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [cli-model.md:1-60](file://wiki/qodercli/entities/cli-model.md#L1-L60)
- [cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)
- [mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [skills.md:1-60](file://raw/qodercli/skills.md#L1-L60)
- [plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)
- [remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)
- [acp.md:1-63](file://raw/qodercli/acp.md#L1-L63)
- [hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)

## 架构总览
QoderCLI 的整体架构围绕“会话—命令—工具—权限—记忆—扩展”的闭环展开。用户通过 TUI 或 Print 模式进入会话，命令系统解析并分发至相应执行器（TUI 命令、Skill、自定义命令），工具与 MCP 服务在权限模型约束下执行，记忆系统提供上下文增强，插件与钩子提供扩展与治理能力。

```mermaid
graph TB
U["用户"]
TUI["TUI/Print 模式"]
CMD["命令系统<br/>/命令解析"]
SK["技能系统<br/>SKILL.md"]
MOD["模型系统<br/>分级/前沿/自定义"]
PERM["权限模型<br/>模式+规则"]
TOOL["工具与 MCP<br/>权限控制"]
MEM["记忆系统<br/>AGENTS.md+自动记忆"]
EXT["插件系统<br/>打包扩展"]
REM["远程控制<br/>本地执行"]
ACP["ACP 协议<br/>IDE 集成"]
HOOK["钩子系统<br/>30 事件 × 5 Handler"]
U --> TUI
TUI --> CMD
CMD --> SK
CMD --> MOD
CMD --> PERM
CMD --> TOOL
CMD --> MEM
CMD --> EXT
CMD --> REM
CMD --> ACP
CMD --> HOOK
```

**图表来源**
- [cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [cli-model.md:1-60](file://wiki/qodercli/entities/cli-model.md#L1-L60)
- [cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)
- [mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)
- [remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)
- [acp.md:1-63](file://raw/qodercli/acp.md#L1-L63)
- [hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)

## 详细组件分析

### 命令系统
- 执行模式
  - TUI 命令：弹出交互界面，仅交互模式可用
  - Skill 命令：加载 bundled skill，支持 headless（-p）
  - 自定义命令：用户编写的 .md 文件，注册为 prompt 命令
- 覆盖度与对比：与 Claude Code 命令高度同构，内置命令约 27 个，已激活 Skill 约 8 个，框架支持但需安装的 Skill 约 12 个
- 自定义命令存储与命名规范：用户级与项目级路径、命名空间与目录含 SKILL.md 的注册行为
- Headless 使用：通过 -p 参数直接调用命令

```mermaid
flowchart TD
Start(["输入 /command"]) --> Mode{"执行模式"}
Mode --> |TUI| TUI_UI["弹出交互界面"]
Mode --> |Skill| LoadSkill["加载 SKILL.md"]
Mode --> |自定义| PromptCmd["注册为 prompt 命令"]
LoadSkill --> RunSkill["headless(-p) 可用"]
PromptCmd --> RunPrompt["按 prompt 执行"]
TUI_UI --> End(["完成"])
RunSkill --> End
RunPrompt --> End
```

**图表来源**
- [cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)

**章节来源**
- [cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)

### 模型系统
- 三种选择方式：分级模型（智能路由）、前沿模型（指定具体模型）、自定义模型（接入第三方 API Key）
- 参数配置：上下文窗口（200K/400K/1M）、思考强度（low/medium/high/xhigh/max）、Fast 模式开关
- 切换方式：TUI 标签页、命令行参数、列出可用模型

```mermaid
flowchart TD
Enter(["进入会话"]) --> Choose{"模型选择方式"}
Choose --> |分级| Auto["智能路由(Auto/Ultimate/Performance/Efficient/Lite)"]
Choose --> |前沿| New["指定前沿模型(Qwen3.7-Max/Plus/...)"]
Choose --> |自定义| Custom["第三方 API Key"]
Auto --> Params["参数调节<br/>上下文窗口/思考强度/Fast"]
New --> Params
Custom --> Params
Params --> Apply(["应用并开始对话"])
```

**图表来源**
- [cli-model.md:1-60](file://wiki/qodercli/entities/cli-model.md#L1-L60)

**章节来源**
- [cli-model.md:1-60](file://wiki/qodercli/entities/cli-model.md#L1-L60)

### 权限模型
- 五种权限模式：default、accept_edits、auto、bypass_permissions(YOLO)、dont_ask
- 决策顺序：deny 规则 → 工具安全检查 → ask 规则 → allow 规则/模式自动允许 → 最终 ask
- 配置位置：用户级、项目级、本地项目级 settings.json，支持通配符与 Bash 工具参数模式匹配

```mermaid
flowchart TD
Start(["工具调用请求"]) --> Deny{"命中 deny 规则?"}
Deny --> |是| Block["阻止执行"]
Deny --> |否| Safety["工具安全检查"]
Safety --> SafetyOK{"通过?"}
SafetyOK --> |否| Ask1["弹窗/Headless 拒绝/Hook 决策"]
SafetyOK --> |是| AskRule{"命中 ask 规则?"}
AskRule --> |是| Ask1
AskRule --> |否| AllowRule{"命中 allow 规则或模式自动允许?"}
AllowRule --> |是| Exec["立即执行"]
AllowRule --> |否| AskLast["最终弹窗/Ask"]
Ask1 --> End(["结束"])
AskLast --> End
Block --> End
Exec --> End
```

**图表来源**
- [cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)

**章节来源**
- [cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)

### 记忆系统
- 双轨机制：AGENTS.md（用户/团队维护的持久指令）与自动记忆（CLI 自动保存的 Markdown 文件）
- AGENTS.md 三级位置：用户级、项目级、本地项目级，支持 @path 引入与向上查找
- 自动记忆：通过环境变量启用，四类内容（user/feedback/project/reference），索引 + 主题文件结构

```mermaid
flowchart TD
Start(["会话启动"]) --> LoadAG["加载 AGENTS.md<br/>用户/项目/本地优先级"]
LoadAG --> AutoMem{"启用自动记忆?"}
AutoMem --> |是| LoadAuto["加载自动记忆索引与主题"]
AutoMem --> |否| SkipAuto["跳过自动记忆"]
LoadAuto --> Merge["合并上下文"]
SkipAuto --> Merge
Merge --> End(["进入对话"])
```

**图表来源**
- [cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)

**章节来源**
- [cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)

### 工具与 MCP
- 工具分类：搜索与探索、读取项目上下文、编辑文件、执行命令、管理上下文、分派与自动化、MCP 工具
- 控制方式：--tools、--allowed-tools、--disallowed-tools、settings.json 权限规则、tools.exclude
- MCP 服务：stdio/SSE/HTTP/WS 类型，作用域 user/local/project，权限系统统一控制

```mermaid
sequenceDiagram
participant User as "用户"
participant CLI as "QoderCLI"
participant Tool as "工具/MCP"
participant Perm as "权限系统"
User->>CLI : "执行命令/请求工具"
CLI->>Perm : "权限决策"
Perm-->>CLI : "allow/ask/deny"
alt allow
CLI->>Tool : "调用工具"
Tool-->>CLI : "返回结果"
CLI-->>User : "输出结果"
else ask
CLI-->>User : "弹窗/Hook 决策"
User-->>CLI : "确认/拒绝"
CLI->>Tool : "按决策调用"
else deny
CLI-->>User : "阻止执行"
end
```

**图表来源**
- [tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)
- [mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)

**章节来源**
- [tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)
- [mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)

### 技能系统
- 将领域专业知识打包为可复用能力，支持自动与手动触发
- 创建方式：AI 辅助（/create-skill）、skills CLI 安装、手动创建
- 存储位置：用户级与项目级，项目级优先

```mermaid
classDiagram
class Skill {
+描述
+指令
+辅助文件
+自动触发
+手动触发
}
class SKILL_MD {
+定义描述
+定义指令
+可选辅助文件
}
class Creator {
+AI辅助创建
+CLI安装
+手动创建
}
Skill --> SKILL_MD : "由 SKILL.md 定义"
Creator --> Skill : "创建/安装"
```

**图表来源**
- [skills.md:1-60](file://raw/qodercli/skills.md#L1-L60)

**章节来源**
- [skills.md:1-60](file://raw/qodercli/skills.md#L1-L60)

### 插件系统
- 将命令、子 Agent、Skill、Hook、MCP server 等扩展能力打包为目录，便于安装、启用与共享
- 目录结构：commands/agents/skills/hooks/output-styles/bin/.mcp.json 等
- 安装与管理：本地目录、npm 包、GitHub 仓库；list/enable/disable/remove
- 优先级：项目级 > 用户级 > Plugin > 内置

```mermaid
flowchart TD
Install["安装插件"] --> Local["本地目录"]
Install --> NPM["npm 包"]
Install --> GH["GitHub 仓库"]
Local --> Enable["启用"]
NPM --> Enable
GH --> Enable
Enable --> Use["在命令/会话中使用"]
```

**图表来源**
- [plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)

**章节来源**
- [plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)

### 远程控制
- 两种模式：远程控制模式（已有会话中开启远程监听）、守护进程模式（后台运行）
- 连接后可实时查看状态、对需审批操作进行交互、从移动端发送新任务
- 与 Cloud Mode 区别：Remote Control 在本地执行，Cloud Mode 在云端 VM 执行

```mermaid
sequenceDiagram
participant Dev as "开发者"
participant CLI as "QoderCLI"
participant Web as "Web 端"
Dev->>CLI : "/remote-control 开启"
CLI-->>Dev : "二维码/URL"
Dev->>Web : "扫码访问"
Web->>CLI : "实时状态/交互"
CLI-->>Web : "运行状态/审批请求"
Dev->>Web : "发送新任务"
Web->>CLI : "转发任务"
CLI-->>Dev : "结果输出"
```

**图表来源**
- [remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)

**章节来源**
- [remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)

### ACP 协议
- 客户端与 Agent 之间的协议，Qoder CLI 实现该协议标准，可被集成到任何实现了 ACP 协议的客户端中（如 Zed IDE）
- 运行模式：默认模式与 Bypass Permissions 模式（等同 --yolo）
- 支持特性：内置工具、Subagent、MCP Server、权限配置、上下文压缩、多模态、文件操作/Terminal

```mermaid
sequenceDiagram
participant IDE as "Zed IDE"
participant ACP as "QoderCLI(ACP)"
participant Agent as "Agent"
IDE->>ACP : "启动 ACP 服务器"
ACP->>Agent : "建立连接"
IDE->>Agent : "发送任务/请求"
Agent-->>IDE : "返回结果/流式输出"
IDE->>Agent : "关闭/重启"
```

**图表来源**
- [acp.md:1-63](file://raw/qodercli/acp.md#L1-L63)

**章节来源**
- [acp.md:1-63](file://raw/qodercli/acp.md#L1-L63)

### 钩子系统
- 在关键节点介入执行流，支持 30 种事件与 5 种 Handler 类型（command/http/mcp_tool/prompt/agent）
- 配置位置：用户级、项目级、本地项目级 settings.json，支持 CLI 参数加载
- 事件覆盖：会话级、轮次级、工具级、子代理级、上下文管理、文件/环境监听、工作树、MCP 交互、展示/通知

```mermaid
flowchart TD
Event["事件触发"] --> Match["匹配条件(Matcher)"]
Match --> Handler{"Handler 类型"}
Handler --> |command| Cmd["Shell 命令(stdin/stdout)"]
Handler --> |http| Http["HTTP POST 请求"]
Handler --> |mcp_tool| MCP["调用 MCP 工具"]
Handler --> |prompt| LLM["LLM 单轮评估"]
Handler --> |agent| SA["启动子代理验证"]
Cmd --> Decision["决策(放行/确认/阻止)"]
Http --> Decision
MCP --> Decision
LLM --> Decision
SA --> Decision
Decision --> End(["继续/阻断/唤醒"])
```

**图表来源**
- [hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)

**章节来源**
- [hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)

## 依赖关系分析
- 组件耦合与内聚
  - 命令系统是入口与中枢，耦合模型、权限、工具、记忆、插件、钩子等模块
  - 权限模型与工具/MCP 系统强耦合，确保安全边界
  - 记忆系统与命令系统、会话生命周期紧密耦合
  - 技能与插件系统通过命令系统对外暴露能力
- 直接与间接依赖
  - 命令系统依赖模型（选择模型）、权限（工具调用）、工具/MCP（执行能力）、记忆（上下文）
  - 钩子系统对命令系统、权限系统、工具系统形成横切依赖
- 外部依赖与集成点
  - ACP 协议用于 IDE 集成
  - MCP 协议用于外部工具接入
  - 远程控制与 Web 端协作

```mermaid
graph LR
CMD["命令系统"] --> MOD["模型系统"]
CMD --> PERM["权限模型"]
CMD --> TOOL["工具/MCP"]
CMD --> MEM["记忆系统"]
CMD --> EXT["插件/技能"]
CMD --> HOOK["钩子系统"]
CMD --> REM["远程控制"]
CMD --> ACP["ACP 协议"]
```

**图表来源**
- [cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [cli-model.md:1-60](file://wiki/qodercli/entities/cli-model.md#L1-L60)
- [cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)
- [mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)
- [remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)
- [acp.md:1-63](file://raw/qodercli/acp.md#L1-L63)
- [hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)

**章节来源**
- [cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [tools.md:1-45](file://raw/qodercli/tools.md#L1-L45)
- [mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [plugins.md:1-71](file://raw/qodercli/plugins.md#L1-L71)
- [remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)
- [acp.md:1-63](file://raw/qodercli/acp.md#L1-L63)
- [hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)

## 性能考虑
- 模型选择与参数
  - 在日常开发中优先使用分级模型的 Auto 模式，兼顾效率与成本
  - 复杂系统设计与高难度分析可选用 Ultimate/Performance 模式，注意成本上升
  - 通过上下文窗口与思考强度参数调节，避免不必要的长上下文与高消耗推理
- 工具与 MCP
  - 使用 --allowed-tools/--disallowed-tools 限制工具集合，减少不必要的 IO 与网络调用
  - 对高频工具调用启用本地 MCP 服务，降低延迟
- 记忆系统
  - 合理启用自动记忆，避免过度膨胀的索引文件影响加载性能
- 权限模型
  - 在自动化流程中使用 accept_edits/auto 模式，减少弹窗与交互带来的性能损耗
- 远程控制与 ACP
  - 远程控制模式适合临时监控，守护进程模式适合持续任务，注意资源占用与并发控制

## 故障排除指南
- 安装与升级
  - 验证安装：qodercli --version
  - 升级：内置 update 或重新安装脚本
  - 禁用自动更新：settings.json 中 general.enableAutoUpdate: false
- 登录与认证
  - 交互式登录（/login）优先于环境变量令牌
  - 环境变量：QODER_PERSONAL_ACCESS_TOKEN
- 权限问题
  - 检查 settings.json 中 permissions.allow/ask/deny 规则
  - 使用 --permission-mode 指定模式，或 --yolo 跳过权限检查（仅可信本地实验）
- 工具与 MCP
  - 确认 MCP 服务已添加与加载，使用 /mcp reload 重新发现
  - 通过权限规则限制 MCP 工具调用范围
- 记忆问题
  - 使用 /memory 管理自动记忆主题文件，必要时清理冗余内容
- 钩子问题
  - 检查 hooks 配置格式与事件匹配条件，关注 Handler 的 timeout 与 once 设置
- 远程控制
  - 确保二维码/URL 可访问，Web 端与 CLI 状态一致

**章节来源**
- [quick-start.md:1-41](file://raw/qodercli/quick-start.md#L1-L41)
- [using-cli.md:1-57](file://raw/qodercli/using-cli.md#L1-L57)
- [cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [mcp-servers.md:1-56](file://raw/qodercli/mcp-servers.md#L1-L56)
- [cli-memory-system.md:1-82](file://wiki/qodercli/concepts/cli-memory-system.md#L1-L82)
- [hooks.md:1-235](file://raw/qodercli/hooks.md#L1-L235)
- [remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)

## 结论
QoderCLI 通过命令系统、模型系统、权限模型、记忆系统、工具与 MCP、技能与插件、远程控制与 ACP、钩子系统等模块，构建了完整的终端 AI 编程代理生态。它既适合日常交互式开发，也支持非交互式自动化与企业级治理，能够灵活适配不同场景下的开发效率与安全性需求。

## 附录

### 快速入门指南
- 安装
  - macOS/Linux：curl -fsSL https://qoder.com/install | bash
  - Windows PowerShell：irm https://qoder.com/install.ps1 | iex
  - 验证：qodercli --version
- 登录
  - 交互式登录：/login → 选择 browser 或 personal access token
  - 环境变量：export QODER_PERSONAL_ACCESS_TOKEN="your_token"
- 使用
  - 进入交互式 TUI：qodercli
  - 非交互式执行：qodercli -p "解释这个项目的架构"
  - 指定工作区：qodercli -w /path/to/project

**章节来源**
- [cli-quickstart.md:1-76](file://wiki/qodercli/guides/cli-quickstart.md#L1-L76)
- [quick-start.md:1-41](file://raw/qodercli/quick-start.md#L1-L41)
- [using-cli.md:1-57](file://raw/qodercli/using-cli.md#L1-L57)

### 常用命令与参数
- TUI 模式：qodercli（进入交互式）
- Print 模式：qodercli -p "prompt" 或 qodercli --print
- 工作区：qodercli -w /path/to/project
- 继续/恢复：qodercli -c 或 qodercli -r <session-id>
- 工具控制：--allowed-tools、--disallowed-tools、--tools
- 模型与参数：--model、--reasoning-effort、--context-window
- 记忆：/memory、/init
- 技能：/skills、/create-skill
- 权限：--permission-mode、--yolo
- 远程控制：/remote-control、/remote-control stop/status
- ACP：qodercli --acp（IDE 集成）

**章节来源**
- [using-cli.md:1-57](file://raw/qodercli/using-cli.md#L1-L57)
- [cli-command-system.md:1-127](file://wiki/qodercli/concepts/cli-command-system.md#L1-L127)
- [cli-model.md:1-60](file://wiki/qodercli/entities/cli-model.md#L1-L60)
- [cli-permission-model.md:1-77](file://wiki/qodercli/concepts/cli-permission-model.md#L1-L77)
- [remote-control.md:1-49](file://raw/qodercli/remote-control.md#L1-L49)
- [acp.md:1-63](file://raw/qodercli/acp.md#L1-L63)