# Cloud Agents 能力演进

> Cloud Agents 平台的版本发布历史，按能力演进时间线组织，用于快速判断 API、控制台与 Agent 能力的引入版本。

## 概述

本页覆盖 Cloud Agents 从 V0.0.2 Beta 到 V0.7.0 的主要版本。平台从「API 驱动单会话 Agent」演进为支持 Forward Mode、自托管沙箱、多 Agent 协作、定时任务与 IM 渠道交付的企业级 Agent 平台。

## 详细内容

### V0.7.0 — 2026-08-06

| 类型 | 内容 |
|------|------|
| 🆕 新增 | **Agent 支持 Browser Use**：可在会话中打开网页、读取内容并完成网页交互分析 |
| 🔧 修复 | QCA 助手结合场景给出 Agent 配置优化建议、模式推荐与接入代码参考；会话积分扣费明细按对话轮次展示 |

### V0.6.0 — 2026-07-23

| 类型 | 内容 |
|------|------|
| 🆕 新增 | **Batch API**：用 JSONL 一次提交大批量任务，支持闲时执行、取消与结果下载 |
| ⚠️ 破坏性 | **Schedule 每次运行使用独立会话**，完成后结果回写原会话；运行中不再开放嵌套管理 Schedule |
| 🆕 新增 | 可用自然语言创建或更新 Skill；支持把 GitHub 仓库挂到 Agent 使用 |
| 🆕 新增 | Channel 链路可观测性增强；显式订阅 thinking 事件可拿到思考内容 |

### V0.5.0 — 2026-07-15

| 类型 | 内容 |
|------|------|
| 🆕 新增 | 控制台切换到 **Forward Mode**，展示独立导航 |
| 🆕 新增 | Forward 模板调试器：创建调试会话、发送消息、上传附件、查看事件流、处理工具审批 |
| 🆕 新增 | 控制台可观测概览：活跃 Session、成功率、Token/Credit 消耗、7 日趋势 |
| 🆕 新增 | 控制台用量与额度展示：月度用量、预算剩余、今日消耗 |
| 🆕 新增 | **Memory Store 支持 Agent 读写**：Agent 可主动整理和维护记忆 |
| 🆕 新增 | Agent 支持原生图片识别 |

### V0.1.0 — 2026-07-07

| 类型 | 内容 |
|------|------|
| 🆕 新增 | **Forward Mode 正式发布**：调用方只需 `template_id` + `identity_id` 即可向终端用户交付预配置 Agent |
| 🆕 新增 | Forward Template 与 Identity：预设模板 + 个性化配置，自动隔离记忆与权限 |
| 🆕 新增 | Forward Schedule：cron、一次性与手动触发，结果可推送 IM 渠道 |
| 🆕 新增 | Forward Channel：内建钉钉、飞书、企微、微信、Slack 等 IM 集成 |
| 🆕 新增 | Identity 删除或 Template 归档后，Runtime Channel 自动归档并停止相关会话 |

### V0.0.8 — 2026-07-05

| 类型 | 内容 |
|------|------|
| 🆕 新增 | Agent 内置 **ImageSearch** 与 **ImageGen** 工具 |
| 🆕 新增 | **Webhook 事件驱动推送**：Agent 与 Session 生命周期变化实时通知开发者 URL |
| 🆕 新增 | 创建 Agent 时可选择上下文窗口大小（200K、1M 等） |
| 🆕 新增 | 文件上传支持图片、文档、压缩包、音视频等更多格式 |
| 🔧 修复 | Session UI 改进；Skill 中心多选批量导入；MCP 交互策略选项 |

### V0.0.7 — 2026-06-30

| 类型 | 内容 |
|------|------|
| 🆕 新增 | **Cloud Use 上线**：Agent 以机器身份安全调用云 API，整合技能市场、MCP 凭据库与 Agent 装配 |
| 🆕 新增 | **诊断助手**：控制台内自动识别报错、推断根因并给出修复建议；一键拉取 events/turns/tool_calls 上下文 |
| 🆕 新增 | **Session 动态 Patch**：运行中可直接 PATCH `tools` / `mcp_servers`，下一轮 turn 生效 |

### V0.0.6 — 2026-06-18

| 类型 | 内容 |
|------|------|
| 🆕 新增 | **自托管沙箱（self_hosted Environment）**：在自己的基础设施上运行 Agent 工具执行，LLM 推理留在云端 |
| 🆕 新增 | **MCP 连接器（Connector）**：通过 Tunnel + SSE 反向连接把内网 MCP 服务器安全传递给 Cloud Agent |
| 🆕 新增 | **自定义初始化脚本**：每个 Session 首次工具调用前自动执行一次 |

### V0.0.5 — 2026-06-14

| 类型 | 内容 |
|------|------|
| 🆕 新增 | **多 Agent 协作**：单次会话中调度多个 Agent 在独立线程中通过 Mailbox 交换消息 |
| 🆕 新增 | **环境变量**：创建会话时传入自定义键值对，Agent 在 Sandbox 中通过 `$ENV_NAME` 使用 |
| 🆕 新增 | **Dreaming（智能记忆）**：会话结束后自动提取关键信息写入 Memory Store |
| 🆕 新增 | **定时任务（Deployments）**：支持 cron 表达式与手动触发；暂停/恢复/归档/自动重试/连续失败自动暂停 |

### V0.0.4 — 2026-06-10

| 类型 | 内容 |
|------|------|
| 🆕 新增 | 创建会话时可直接挂载 GitHub 仓库作为会话资源 |
| 🆕 新增 | 多模型透出：Qwen、DeepSeek、GLM、Kimi、MiniMax，以 `${price_factor}x` 展示积分倍率 |
| 🆕 新增 | 自定义 Agent 工具（`type: custom`）由客户端实现执行逻辑 |
| 🆕 新增 | 工具权限策略：`always_allow` / `always_ask` / `always_deny`；MCP 支持按 server 前缀整体授权 |
| 🔧 修复 | SSE 支持 Last-Event-ID 断点续传；事件列表游标分页；文件列表优化；技能数 20 上限前端拦截 |

### V0.0.3 — 2026-06-02

| 类型 | 内容 |
|------|------|
| 🆕 新增 | Agent 产物可通过文件 API 下载 |
| 🆕 新增 | 上传文件可自定义挂载路径 |
| 🔧 修复 | 事件流断点续传；会话详情页布局优化 |

### V0.0.2 — 2026-05-27

| 类型 | 内容 |
|------|------|
| 🆕 新增 | **Cloud Agents Beta 发布**：全托管 AI Agent 平台，支持 REST API 部署 |
| 🆕 新增 | Agent API、Environment API、Session API、Events API、Files API、Vaults API、Skills API、Memory Stores API |
| 🆕 新增 | 托管 Sandbox、最长 26 小时 Session、8 种内置工具、MCP 扩展、SSE 事件流 |

## 交叉引用

- [[agent]] — Agent 配置模板
- [[session]] — 有状态工作会话
- [[environment]] — 执行环境与自托管沙箱
- [[deployment]] — 定时任务与部署
- [[skill]] — Skill 创建与挂载
- [[memory-store]] — Memory Store 读写
- [[vault]] — MCP 凭据库
- [[forward-channel]] — Forward Mode IM 渠道
- [[forward-schedule]] — Forward 定时任务
- [[forward-batch]] — Batch API
- [[sse-event-stream]] — SSE 事件流与断点续传
- [[self-hosted-environment]] — 自托管环境
- [[tools]] — 内置与自定义工具
- [[permission-model]] — 工具权限策略

## 来源

- raw/release-notes/cloud-agents.md [official-docs] 2026-08-15
