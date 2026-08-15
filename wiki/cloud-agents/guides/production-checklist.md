# 生产环境上线清单

> 把 Cloud Agents 投入生产前的检查项，覆盖版本稳定性、安全、可靠性、成本与自动化。

## 概述

把 Cloud Agents 从 demo 推到生产前，逐项核对本清单：稳定性（版本钉住、超时与重试）、安全（凭据走 [[vault]]、权限收敛）、可靠性与可观测（事件流与账单）、成本。清单按主题分节，每项都指向对应实体/概念页的细节。

## 稳定性

- [ ] **锁定 Agent 版本**：创建 [[session]] 用 `{"id":...,"type":"agent","version":N}`，避免 Agent 更新影响线上（见 [[occ-versioning]]）
- [ ] **并发更新用 OCC**：更新 Agent/Memory 携带 `version`/`content_sha256`，处理 409
- [ ] **等待 idle 再发消息**：始终等 `session.status_idle` 或先 cancel，避免 409（见 [[session-lifecycle]]）

## 安全

- [ ] **最小工具集**：生产 Agent 只启用必要 [[tools]]；危险工具设 `always_ask`/`always_deny`（见 [[permission-model]]）
- [ ] **网络收敛**：⚠️ `config.networking`（`allowed_hosts`/`limited`）已从 2026-08-15 官方文档移除且标为 [disputed]（见 [[environment]]）——新集成不要依赖它做唯一边界，改用下游服务侧鉴权 + 工具权限收敛
- [ ] **凭据走 Vault**：不硬编码 Token，用 [[vault]] 注入；定期轮转（删除重建 credential）
- [ ] **GitHub 最小权限 PAT**：fine-grained + 短有效期，任务后吊销；勿把含 token 的请求/响应写日志（见 [[github-integration]]）
- [ ] **MCP 出口白名单**：MCP Server 放行 `8.216.144.48/28`
- [ ] **敏感记忆 redact**：Memory 版本含敏感内容时 redact（见 [[memory-store]]）

## 可靠性与可观测

- [ ] **订阅 Webhook**：用 [[webhook]] 监听生命周期事件——只订阅 2026-08-15 具名事件目录（`session.updated/deleted/status_*`、`session.thread_*`、`agent.*`、**新增 `deployment_run.*`**）；幂等去重（事件 ID `whe_`）+ 监控 `consecutive_fail`（>20 降级）；签名校验仍建议保留（官方文档已删签名说明，见该页 [disputed]）
- [ ] **SSE 适配 2026-08-24 变更**：历史走 List Events、SSE 只收增量、重连必带 `Last-Event-ID`、先确认连接建立再触发操作（见 [[sse-event-stream]]）
- [ ] **SSE 断线重连**：实现 `Last-Event-ID` 重连（见 [[sse-event-stream]]）
- [ ] **退避重试**：对 5xx/429 指数退避（1s→2s→4s，≤3 次）
- [ ] **跨天产物持久化**：容器磁盘 24h 回收前用 [[file]] API 上传关键产物（见 [[container-sandbox]]）
- [ ] **用 Outcome 保质量**：关键任务定义 `user.define_outcome`（见 [[outcome-rubric]]）

- [ ] **账单与成本可观测**：按 Session `usage.total_credits`（快照值，按 Session ID **覆盖**而非累加）+ `span.model_request_end` 的 `model_usage.credits` 做双粒度归因；注意两者**不含沙箱费**，估账单会偏低 5%–10%（见 [[ca-billing]]）
- [ ] **不用 PAT 跑生产调度**：改用服务账号令牌（SAT），避免个人令牌过期/离职导致中断（见 [[api-conventions]]）

## 自动化与规模

- [ ] **定时任务用 Deployment**：周期性巡检/报告用 [[deployment]]（cron + initial_events）；面向终端用户的「每天 9 点帮我……」走 [[forward-schedule]] / [[nl-schedule-management]]
- [ ] **对客交付用 Forward Mode**：多用户/IM/批量场景用 [[forward-mode]]（Template/Identity + [[forward-channel]]/[[forward-schedule]]/[[forward-batch]]）
- [ ] **自托管算力**：合规/内网需求用 [[self-hosted-environment]]

## 交叉引用

- [[deployment]] / [[forward-mode]] — 生产化交付形态
- [[api-conventions]] / [[troubleshooting]] — 约定与排障
- [[cloud-use]] — 受治理身份操作云资源的权限分级

## 来源

- 综合 raw/cloud-agents/ 全量页面（define-agent/sessions/environments/vaults/webhooks/github-repositories/billing/sse-initial-connection-behavior-change/best-practices）[official-docs] 2026-08-15
