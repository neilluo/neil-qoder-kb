# Desktop MCP 集成（Model Context Protocol）

> Desktop 通过 MCP 把外部 API、数据库、本地命令行工具接入 Agent 工具集；支持 STDIO 与 SSE（含 Streamable HTTP）两种传输，配置在 IDE 设置的 MCP 面板中以 JSON 编辑。

## 概述

MCP 是 Agent 的"外设总线"：Desktop 自身只提供文件、终端、浏览器等内置工具，任何超出这个范围的能力（Jira、GitHub、内部 API、私有数据库）都靠挂 MCP 服务补齐。Desktop 侧的特点是**有 UI**：MCP 广场一键安装、连接状态图标、工具列表展开、按服务设置请求超时，这些在 CLI 侧都要手写配置。

## 详细内容

### 两种传输类型

| 传输 | 通信方式 | 部署形态 | 适用 |
|------|---------|---------|------|
| **STDIO** | 通过 stdin/stdout 流通信 | 本地进程 | 本地工具、CLI 集成；需要本地环境（Node/Python 等），面向熟练开发者 |
| **SSE** | 客户端 HTTP POST 发请求，服务端事件流回响应 | 远程托管 | 配置最简单，官方推荐新手与快速原型 |

**Streamable HTTP**：不需要单独选类型 —— 按 SSE 的方式填 `url`，Desktop 会**自动识别并使用**。

### 配置入口与 JSON 结构

入口：右上角用户图标 或 `⌘⇧,`（macOS）/ `Ctrl+Shift+,`（Windows）→ **Qoder IDE 设置** → 左侧 **MCP**。

**我的服务**标签页 → 右上角 **+ 添加** → 弹出 JSON 文件编辑 → 关闭并点保存。

STDIO 形态（`command` + `args` + 可选 `env`）：

```json
{
  "mcpServers": {
    "github": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-github"],
      "env": { "GITHUB_PERSONAL_ACCESS_TOKEN": "<YOUR_TOKEN>" }
    }
  }
}
```

SSE / Streamable HTTP 形态（`type` + `url`）：

```json
{
  "mcpServers": {
    "fetch": {
      "type": "sse",
      "url": "https://mcp.api-inference.modelscope.net/******/sse"
    }
  }
}
```

保存后服务出现在列表中，**链接图标 = 连接成功**；展开条目可查看该服务暴露的工具清单。

### 请求超时（Request Timeout）

在服务详情里有 **服务超时时长（Request Timeout）** 下拉框，按服务粒度设置单次 MCP 请求超时。超时后本次调用自动终止并在会话中显示超时提示 —— 排查"MCP 调用卡住"时先看这里，而不是重启 IDE。

### MCP 广场与一键修复

- **MCP 广场**标签页可浏览并一键 **安装**。
- 部分服务需要额外环境变量（`API_KEY` / `ACCESS_TOKEN` 等），**必须手动补**，广场不会代填。
- 服务因缺依赖启动失败时，点 **一键修复**；仍失败则手动装依赖。具体错误码与处置见 [[desktop-troubleshooting]]。

### 调用时的授权行为

Desktop 自动依据**用户提示 + 工具名称与描述**选择 MCP 工具。调用前会请求确认：

- 按 `⌘⏎`（macOS）/ `Ctrl+Enter`（Windows）执行；
- 在确认框中勾选可**自动运行后续所有 MCP 服务调用**；
- 执行后结果显示在会话中，可展开查看完整输入与输出。

需要更强的门禁（按工具名/参数拦截、留审计）时用 Hooks 的 `PreToolUse` / `PermissionRequest` 事件，MCP 工具在 Hook 里的名字形如 `mcp__<server>__<tool>`，见 [[desktop-hook-system]]。

### Desktop 与 CLI 的差异边界

| 维度 | Desktop | CLI（见 [[cli-tool-mcp]]） |
|------|---------|------|
| 配置方式 | 设置面板内 JSON 编辑 + 保存提示 | 配置文件/命令行 |
| 服务发现 | **MCP 广场**一键安装 + 一键修复依赖 | 无图形广场 |
| 连接状态 | 链接图标 + 可展开工具列表 | 靠命令输出判断 |
| 超时控制 | 每服务 **Request Timeout** 下拉框 | 配置项 |
| 授权确认 | 弹窗 + `⌘⏎` + "自动运行后续"勾选 | 权限模型见 [[cli-permission-model]] |

协议层与工具命名是一致的，因此同一个 MCP 服务的 JSON 片段基本可以在两侧复用。[inferred]

## 交叉引用

- [[cli-tool-mcp]] — CLI 侧 MCP 集成，协议一致、配置入口不同
- [[desktop-troubleshooting]] — MCP 连接失败、依赖缺失、超时的处置表
- [[desktop-hook-system]] — 用 `PreToolUse` 拦截 `mcp__<server>__<tool>` 调用
- [[desktop-agent-mode]] — MCP 工具在 Agent 模式下的调用链路
- [[desktop-extensions-guide]] — MCP 与 Skill / Plugin / Subagent 的定位区别
- [[desktop-context-engineering]] — MCP 返回内容进入上下文的成本考量
- [[cli-permission-model]] — CLI 侧的工具授权模型对照

## 来源

- raw/qoderdesktop/user-guide/chat/model-context-protocol.md [official-docs] 2026-08-15
- raw/qoderdesktop/troubleshooting/mcp-common-issue.md [official-docs] 2026-08-15
