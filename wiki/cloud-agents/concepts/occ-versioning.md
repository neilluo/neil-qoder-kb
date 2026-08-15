# 乐观并发控制（OCC）

> Cloud Agents 用乐观并发控制防止多方并发修改互相覆盖：更新携带你持有的版本/摘要，与服务端不一致则返回 **409**。

## 概述

平台用乐观并发控制（OCC）防止并发写互相覆盖，有两种载体：[[agent]] 用整数 `version`，Memory 用 `content_sha256`。更新时必须回传读到的版本标识，冲突返回 409。本页给出两种工作流的正确写法与常见踩坑。

## 两种 OCC 载体

| 资源 | 并发令牌 | 冲突表现 |
|------|---------|---------|
| [[agent]] | 整数 `version`（从 1 递增） | 缺失 → 400；过期 → 409 `conflict_error`（`"Version conflict. Expected version N, got M."`） |
| [[memory-store]] Memory | 内容 `content_sha256` | 更新传上次读到的 sha256，不一致 → 409 |

此外，创建类接口可用 `Idempotency-Key`（如 Forward Template/Batch）；相同键但不同请求体复用返回 409。

## Agent 版本工作流

1. 创建时 `version=1`，每次成功更新自动 +1
2. 更新**必须**带当前 `version`；数组字段（tools/mcp_servers/skills）显式传入时整体替换
3. 处理 409：`GET` 拿最新 `version` → 合并变更 → 用新 `version` 重新 `POST`
4. 生产建议在创建 [[session]] 时用 `{"id":...,"type":"agent","version":N}` **锁版本**，避免新版本影响线上行为（已存在 Session 绑定的是旧快照，不受更新影响）

## Memory 并发工作流

`POST /memory_stores/{id}/memories/{mid}` 携带 `content_sha256`（上次 GET 到的值）；若期间有并发写入导致服务端内容变化，返回 409，需重新 GET 后重试。省略 `content_sha256` 则跳过校验（后写覆盖）。

## 交叉引用

- [[agent]] — `version` 字段与更新语义
- [[memory-store]] — `content_sha256` 并发控制
- [[api-conventions]] — 409 `conflict_error` 与 `Idempotency-Key`

## 来源

- raw/cloud-agents/define-agent.md [official-docs] 2026-08-15 — 版本管理
- raw/cloud-agents/memory-stores.md [official-docs] 2026-08-15 — `content_sha256`
