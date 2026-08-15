# 权限模型（工具权限策略）

> 控制 Agent 调用工具时是允许、询问还是拒绝。内置工具与 MCP 工具被评估为 `allow`/`ask`/`deny`；client-side 自定义工具始终暂停由客户端执行。

## 概述

工具调用的准入由 `permission_policy`（allow / ask / deny）决定。命中 `ask` 时 Session 进入 `requires_action`，需客户端回 `user.tool_confirmation` 才能继续。本页说明策略配置粒度、Pending Action 全流程、相关事件与超时行为。

## 权限策略

在 [[tools]] 的 `configs[].permission_policy.type` 配置：

| policy | 运行时 `evaluated_permission` | 行为 |
|--------|------------------------------|------|
| `always_allow` | `allow` | 平台直接执行 |
| `always_ask` | `ask` | 当前 turn 暂停，等待 `user.tool_confirmation` |
| `always_deny` | `deny` | 平台向 Agent 返回被拒绝的工具结果 |

工具调用事件携带 `evaluated_permission`：`agent.tool_use`（内置）、`agent.mcp_tool_use`（MCP，含 `mcp_server_name`）、`agent.custom_tool_use`（自定义，始终由客户端执行，不支持 permission_policy）。`configs[].enabled:false` 会隐藏并拒绝该工具。

## Pending Action 流程（requires_action）

当工具需要确认或客户端执行时：

1. 事件流先发 `agent.tool_use` / `agent.custom_tool_use`
2. 再发 `session.status_idle`，其 `stop_reason.type = "requires_action"`，`stop_reason.event_ids` 列出待响应事件 ID
3. 客户端 `POST /sessions/{id}/events` 发送响应事件（用工具事件的 `evt_...` ID 作为 `tool_use_id`）
4. Agent 在同一 turn 继续

Pending action **不会自动超时**，保持 pending 直到被解决或 session/turn 取消；一个 turn 可有多个待响应（逐个响应 `event_ids`）。

## 响应事件

- 批准：`{"type":"user.tool_confirmation","tool_use_id":"evt_...","result":"allow"}`
- 拒绝：`...,"result":"deny","deny_message":"..."`
- 自定义工具结果：`{"type":"user.custom_tool_result","custom_tool_use_id":"evt_...","content":[...]}`

## 交叉引用

- [[tools]] — 权限在工具 `configs` 中配置
- [[event]] — 工具调用与确认事件；[[sse-event-stream]] — 实时接收
- [[session]] — turn 暂停与继续
- [[cloud-use]] — 用 allow/ask/deny 做云操作风险分级
- [[api-conventions]]

## 来源

- raw/cloud-agents/permission-policies.md（permission policy）[official-docs] 2026-08-15
- raw/cloud-agents/api/agents/schemas.md（permission policy）[official-docs] 2026-08-15
