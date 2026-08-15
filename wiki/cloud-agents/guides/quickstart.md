# 快速开始（5 步）

> 只用 curl 跑通第一个 Cloud Agent：获取令牌 → 选环境 → 创建 Agent → 创建 Session → 收发消息。

## 概述

从零跑通一次 Cloud Agents 任务的最短路径：拿 PAT → 建 [[environment]] → 建 [[agent]] → 建 [[session]] 并发消息 → 读事件与产物。本页给出可直接复制的 curl 序列与真实响应结构，是新接入方的第一站；细节配置见各实体页。

## 第 1 步：获取 PAT

控制台「设置 → 个人访问令牌」创建（`pt-` 前缀，仅显示一次）：

```bash
export QODER_PAT="pt-your-token"
```

## 第 2 步：选择环境

```bash
curl -s https://api.qoder.com/api/v1/cloud/environments -H "Authorization: Bearer $QODER_PAT"
```

新账号无预置环境时先创建（若返回空数组也可能是 PAT 权限问题）——**2026-08-15 起官方示例只传 `name`**，不再传 `config.networking`：

```bash
curl -s -X POST https://api.qoder.com/api/v1/cloud/environments \
  -H "Authorization: Bearer $QODER_PAT" -H "Content-Type: application/json" \
  -d '{"name":"default"}'
```

创建后回显的 `config` 形如 `{"type":"cloud","packages":{"type":"packages","apt":[],"npm":[],"pip":[]}}`——**已不再含 `networking`**（见 [[environment]] 的 [disputed] 标注）。用 `jq` 抽取：`ENV_ID=$(curl -s .../environments -H "..." | jq -r '.data[0].id')`。

## 第 3 步：创建 Agent

```bash
curl -s -X POST https://api.qoder.com/api/v1/cloud/agents \
  -H "Authorization: Bearer $QODER_PAT" -H "Content-Type: application/json" \
  -d '{"name":"my-first-agent","model":"ultimate",
       "system":"你是高效的编程助手。",
       "tools":[{"type":"agent_toolset_20260401",
                 "enabled_tools":["Bash","Read","Write","Edit","Glob","Grep","WebFetch","WebSearch"]}]}'
```

返回 `version:1`。模型 ID 见 [[model]]，工具见 [[tools]]。

## 第 4 步：创建 Session

必填 `agent` + `environment_id`：

```bash
curl -s -X POST https://api.qoder.com/api/v1/cloud/sessions \
  -H "Authorization: Bearer $QODER_PAT" -H "Content-Type: application/json" \
  -d '{"agent":"agent_xxx","environment_id":"env_xxx"}'
```

生产建议锁版本：`"agent":{"id":"agent_xxx","type":"agent","version":1}`。新 Session 为 `idle`。

## 第 5 步：发消息 + 收事件

发消息（`content` 须为 content block 数组，body 用 `events` 包裹）：

```bash
curl -s -X POST "https://api.qoder.com/api/v1/cloud/sessions/$SESSION_ID/events" \
  -H "Authorization: Bearer $QODER_PAT" -H "Content-Type: application/json" \
  -d '{"events":[{"type":"user.message","content":[{"type":"text","text":"用 Python 写斐波那契并测试。"}]}]}'
```

SSE 收事件（`heartbeat` 约 15s 一次；等 `session.status_idle` 表示本轮结束）：

```bash
curl -s -N "https://api.qoder.com/api/v1/cloud/sessions/$SESSION_ID/events/stream" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 交叉引用

- [[agent]] / [[environment]] / [[session]] — 三大实体
- [[event]] / [[sse-event-stream]] — 事件与流式
- [[api-conventions]] — 网关/认证/错误；[[troubleshooting]] — 常见错误

## 来源

- raw/cloud-agents/quickstart.md [official-docs] 2026-08-15
