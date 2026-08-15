# Cloud Use（用云）

> 让云端运行的 Agent 以受治理的机器身份操作你的阿里云资源，在云上闭环完成运维、数据分析、数据处理、成本治理等任务。

## 概述

Cloud Use 通过 **OAuth 授权阿里云 OpenAPI MCP** + 按需导入**阿里云官方 Skill** 实现。之后在云端会话里，Agent 以平台注入的机器身份，通过 MCP 调用阿里云 OpenAPI 配合 Skill 完成任务——可 7×24 长期运行、按事件（如告警 Webhook）实时触发，云操作全程服务端留痕可审计。

## 接入五步（均在控制台）

1. **获取专属 MCP URL**：阿里云 OpenAPI 门户 MCP 接入页（中国站 `api.aliyun.com/mcp` / 国际站 `api.alibabacloud.com/mcp`），选 Streamable HTTP Endpoint 复制地址。
2. **在阿里云 RAM 安装官方应用**：RAM 控制台「第三方应用 → 安装官方应用 → OpenAPI MCP Server」。**这是 OAuth 授权的前置条件**，未安装会报「应用未被授权安装」。
3. **创建密钥库（[[vault]]）并授权**：控制台「密钥 → 添加」，凭证类型选 `MCP OAuth`，MCP 服务器选「阿里云 Cloud Use」（或自定义 URL 填步骤 1 地址），完成一次 OAuth 授权跳转，状态变「已授权」。
4. **在 Agent 绑定该 MCP**：Agent 的 MCP Servers 配置中选用步骤 3 的 MCP OAuth 凭证。
5. **创建会话时关联 Vault**：发起会话时选该 Agent 并关联对应 Vault，平台自动把 OAuth Token 注入 MCP 调用链路。

导入用云 Skill：控制台「技能 → 创建 → 从技能中心导入」，选「Cloud Use」分类或搜索官方 Skill（RAM 权限诊断、DataWorks 数据开发、Quick BI 智能问数等）。

## 典型场景与权限建议

以 [[permission-model]] 的 `allow`/`ask`/`deny` 控制风险：

| 场景 | 产出 | 权限建议 | 触发 |
|------|------|---------|------|
| 应急处理 | 告警→定位→止血→修复 PR | 日志/监控只读 `allow`；重启/扩容/切流 `ask`；删除/释放 `deny` | 告警 Webhook 实时 |
| 数据分析 | 探 schema→跑 SQL→出图→归因 | 取数/只读 SQL `allow`；写操作 `deny` | 实时问答 / 每日大盘 |
| 数据处理 | 读源→清洗/聚合→写目标→校验 | 读源 `allow`；写回/OSS `ask`；删源 `deny`（须幂等可复跑） | 每日跑批（cron） |
| 成本治理 | 账单/利用率→Top 成本项+修复清单 | 只读 `allow`；停闲置/降配 `ask` | 每日定时（cron） |

## 与「本地 Coding Agent + 阿里云 MCP」的区别

Cloud Use 的 Agent 运行在云端、可长期在线、按事件触发、不依赖本地机器；凭据由平台托管注入不落本地；每步云操作服务端留痕可审计。费用计入完成 OAuth 授权的那个阿里云账号。

## 交叉引用

- [[vault]] — MCP OAuth 凭据托管（配一次多处可挂）
- [[permission-model]] — 工具级 allow/ask/deny 风险分级
- [[tools]] — MCP Server 工具配置
- [[deployment]] / [[forward-schedule]] — 定时/事件触发用云任务
- [[cloud-agents-vs-qoderwake]] — 云端 vs 本机数字员工选型

## 来源

- raw/cloud-agents/best-practices/cloud-use.md [official-docs] 2026-08-15
