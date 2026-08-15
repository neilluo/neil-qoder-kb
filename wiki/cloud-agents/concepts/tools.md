# Tools（Agent 工具）

> 工具决定 [[agent]] **能做什么**。通过 Agent 的 `tools` 数组配置三类工具——内置工具集、MCP 工具、client-side 自定义工具，并可对每个工具设置权限策略。

## 概述

`tools` 是工具对象数组，每项通过 `type` 区分结构。整个字段省略或 `[]` 时模型层拿不到任何工具（仅纯文本对话）。工具配置绑定在 Agent 上，同一 Agent 的所有 Session 共享（Session 级不可覆盖工具）。

| type | 说明 |
|------|------|
| `agent_toolset_20260401` | 内置工具集（白名单/黑名单/单工具配置） |
| `browser_toolset_20260714` | **Browser Use（Beta）** —— 浏览器自动化工具集 |
| `mcp_toolset` | 外部 MCP server 暴露的工具 |
| `custom` | client-side 自定义工具（平台不执行，由客户端回传结果） |

> 不再支持旧的每工具一对象 schema（如 `{"type":"bash_20250124"}`）。版本后缀（`_20260401`）会随新版本变化，建议关注 Changelog。

> ⚠️ 传入 `tools` 即**整体覆盖**现有配置 —— 想同时保留内置工具集和 Browser Use，必须一次传全集。

## 内置工具集

`{"type":"agent_toolset_20260401", "enabled_tools":[...], "disallowed_tools":[...], "configs":[...]}`

内置工具名（精确写法）：`Bash`、`Read`、`Write`、`Edit`、`Glob`、`Grep`、`WebFetch`、`WebSearch`、`ImageSearch`、`ImageGen`、`DeliverArtifacts`（把 `/data/` 下产物投递给用户）。

- `enabled_tools` 非空 = 严格白名单（列表外对模型不可见）；省略/`[]` = 启用默认内置工具集，且仍继续叠加 `disallowed_tools` 与 `configs[].enabled`
- `disallowed_tools` = 黑名单（不能与 enabled_tools 重叠）
- 未知工具名返回 400 `"unknown tool name 'Foo'"`

## Browser Use（Beta）

浏览器自动化能力，需**同时**满足工具集声明与 Beta 请求头：

```json
{"tools": [{"type": "browser_toolset_20260714"}]}
```

```
x-qoder-beta: browser-use-2026-07-14
```

| 要点 | 说明 |
|------|------|
| 启用范围 | 一次启用**全部** `browser_*` 工具，不支持子选 |
| 可接受字段 | **只接受 `type`**；不支持 `enabled_tools` / `disallowed_tools` / `configs` |
| 附加能力 | 开启 [[session]] 实时预览 |
| 请求头 | 缺少 `x-qoder-beta` 时不生效 |

因为不支持子选且不接受 `configs`，Browser Use 工具**无法逐个设置 `permission_policy`** —— 需细粒度管控时请评估风险。[inferred]

## MCP 工具

`mcp_servers[]` 声明服务器：`{name（Agent 内唯一）, type:"url", url（Streamable HTTP MCP endpoint）}`；MCP server 鉴权通过 [[vault]] 配置。再用 `{"type":"mcp_toolset", "mcp_server_name":"...", "configs":[...]}` 启用其工具，`configs[].name` 用 MCP 暴露的原始工具名。

## 自定义工具

`{"type":"custom", "name", "description", "input_schema"}`（`input_schema` 须是 `type:"object"` 的 JSON Schema）。名称大小写不敏感去重，不能与内置工具重名或以 `mcp__` 开头。Agent 调用时 Session 以 `requires_action` 暂停，客户端执行后通过 `user.custom_tool_result` 回传（自定义工具**不支持** `permission_policy`）。

## 权限策略

在 `configs[].permission_policy.type` 设 `always_allow` / `always_ask` / `always_deny`（仅内置与 MCP 工具）。运行时投影为事件的 `evaluated_permission`（`allow`/`ask`/`deny`），详见 [[permission-model]]。`configs[].enabled:false` 隐藏并拒绝该工具。

## 交叉引用

- [[agent]] — `tools` 配置载体；[[vault]] — MCP server 鉴权
- [[permission-model]] — 工具权限与确认流程
- [[nl-schedule-management]] — Forward 侧的托管工具（与本页三类工具不同体系）
- [[skill]] / [[tools-vs-skills]] — 工具 vs 技能
- [[github-integration]] / [[cloud-use]] — 依赖 Bash 与 MCP 工具的典型场景
- [[api-conventions]] — 请求约定

## 来源

- raw/cloud-agents/tools.md（Agent tool / MCP server / browser toolset）[official-docs] 2026-08-15
- raw/cloud-agents/api/agents/schemas.md（Agent tool / MCP server / browser toolset）[official-docs] 2026-08-15
