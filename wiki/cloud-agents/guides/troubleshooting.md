# 排障指南

> Cloud Agents 常见错误的诊断与解决。所有错误遵循统一信封（`error.type` + `request_id`，见 [[api-conventions]]）；按 `error.type` 而非 HTTP 码判断。

## 概述

按「症状 → 根因 → 处置」组织的排障速查表，覆盖认证与请求、Session 执行、事件流与文件、Webhook 与调度等高频故障。优先给出可判定的错误码/字段特征，再给修复动作与对应细节页链接。

## 认证与请求

| 症状 | 原因 | 解决 |
|------|------|------|
| 401 `authentication_error` | PAT 缺失/无效/过期，或用了 `x-api-key` | 检查 `Authorization: Bearer $QODER_PAT`，重建令牌 |
| 400 `invalid_request_error`（创建 Agent） | `model` 无效、`tools` 非数组、JSON 错误 | 校验 body；`model` 用 [[model]] 返回的 ID |
| 400 请求体过大 | 超 4MB 被截断 | 拆分请求；大文件走 [[file]] API |
| 413 `request_too_large_error` | 上传体超限（如 Skill zip > 50 MB） | 缩小包体积；大资源拆分或改用 [[file]] API，见 [[skill]] |
| 403 `permission_error` | PAT 无权访问目标资源 | 确认资源归属与 PAT 权限范围 |

## Session 执行

| 症状 | 原因 | 解决 |
|------|------|------|
| 向 running 发消息 → 409 | Session 正在处理 turn | 等 `session.status_idle` 或先 `POST /cancel`，见 [[session-lifecycle]] |
| Session 一直 idle 收不到事件 | 未发 `user.message` | 发送消息事件（body 用 `events` 包裹） |
| Turn 卡在 requires_action | 有待确认工具调用 | 按 `stop_reason.event_ids` 发 `user.tool_confirmation`，见 [[permission-model]] |
| 更新 Agent → 409 `conflict_error` | 版本过期 | GET 最新 `version` → 合并 → 重新 POST，见 [[occ-versioning]] |

## 事件流与文件

| 症状 | 原因 | 解决 |
|------|------|------|
| **SSE 连上了但什么事件都没收到 / 收不到历史** | ⚠️ **2026-08-24 起破坏性变更**：不带 `Last-Event-ID` 建连不再回放历史（连最新一条也不补发） | 先用 List Events 拉历史，SSE 只收增量；「先发消息再建连」的写法必须改为先确认连接建立。完整适配见 [[sse-event-stream]] |
| SSE 断线 | 网络中断 | 带 `Last-Event-ID` 重连（**重连必须带游标**，否则丢掉断线期间事件）；在途 delta 行为见 [[sse-event-stream]] |
| `GET /environments` 返回 `[]` | 新账号无环境 / PAT 无权限 | 创建默认环境；核对 PAT 工作区权限 |
| 下载文件 → 403 | `downloadable=false` | 仅 `downloadable=true` 的文件可经 `/content` 下载，见 [[file]] |
| Memory 更新 → 409 | 并发写入（`content_sha256` 不符） | 重新 GET 该 memory 再重试，见 [[memory-store]] |
| 磁盘上的文件丢失 | 容器 24h 未活跃被回收 | 关键产物用 [[file]] API 上传，见 [[container-sandbox]] |

## GitHub / MCP

| 症状 | 原因 | 解决 |
|------|------|------|
| `gh`/git 返回 401 | PAT 过期/被吊销/无对应权限 | 新建 Session 用新 PAT，见 [[github-integration]] |
| MCP 调用到不了 MCP Server | 防火墙未放行出口 IP | 白名单 `8.216.144.48/28`，见 [[container-sandbox]] |
| Webhook 收不到某类事件 | 该事件已不在 2026-08-15 官方具名事件目录（如 `session.created`、`vault.*`） | 核对 `GET /webhook_endpoints/{id}` 回显的 `events`，改用 SSE/轮询兜底，见 [[webhook]] |
| Agent 找不到挂载的文件/仓库 | `mount_path` 不在 `/data` 下（默认 `/mnt/session/uploads/...`） | 显式指定 `/data/...`，见 [[file]] / [[github-integration]] |
| 5xx / 429 | 服务端错误 / 网关突发抑制 | 指数退避重试（1s→2s→4s，≤3 次） |

## 交叉引用

- [[api-conventions]] — 错误信封与错误类型
- [[session-lifecycle]] / [[permission-model]] / [[occ-versioning]] — 对应机制
- [[quickstart]] — 回顾正确的初始化流程；[[production-checklist]] — 上线前预防性检查

## 来源

- raw/cloud-agents/api/conventions/errors.md [official-docs] 2026-08-15
- raw/cloud-agents/quickstart.md [official-docs] 2026-08-15
- raw/cloud-agents/sessions.md [official-docs] 2026-08-15
- raw/cloud-agents/sse-initial-connection-behavior-change.md [official-docs] 2026-08-15
