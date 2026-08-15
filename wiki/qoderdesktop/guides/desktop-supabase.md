# Qoder Desktop Supabase 集成

> 通过 OAuth 一键把 Supabase 项目接入 Quest，让 Agent 感知真实数据库 Schema 后再写代码，覆盖 PostgreSQL、认证、存储与实时更新四类后端能力。

## 概述

Supabase 集成解决 AI 写后端代码时最大的信息缺口：**Agent 不知道你的表结构**。接入后 Qoder 会读取并预览 Schema，让生成的查询、模型定义和迁移脚本对齐真实数据库，而不是凭猜测编造字段。集成入口在 Quest 右侧功能区。

## 详细内容

### 能力构成

| 能力 | 说明 |
|------|------|
| OAuth 一键授权 | 无需手工填连接串或粘贴密钥 |
| 多项目连接 | 可同时连接多个 Supabase 项目 |
| Schema 预览 | 在 Quest 内直接查看表与字段结构 |
| AI 感知数据库结构 | Schema 进入 Agent 上下文，生成的代码对齐真实表结构 |

覆盖的 Supabase 服务：

| 服务 | 用途 |
|------|------|
| **PostgreSQL 数据库** | 关系型数据存储与查询 |
| **用户认证** | 注册、登录、会话管理 |
| **文件存储** | 对象存储与访问控制 |
| **实时更新** | 数据变更的实时订阅推送 |

### 接入四步

1. 在 Quest 右侧功能区打开 Supabase 面板。
2. 点击授权，走 OAuth 流程完成账号关联。
3. 选择要连接的项目（**只能连接处于活跃状态的项目**）。
4. 连接成功后预览 Schema，随后在对话中直接让 Agent 基于真实结构写代码。

### ⚠️ 风险边界

**AI 的建表、改 Schema 操作会直接作用于已连接的 Supabase 项目**，不是沙箱内的模拟操作。这意味着：

- 不要把生产项目直接连上做探索性开发；优先连开发/预发项目。
- Schema 变更类指令建议先让 Agent 输出迁移方案再执行，配合 [[desktop-scheduled-tasks]] 的审查面板确认 Diff。
- 需要更强的执行阻断时，用 [[desktop-hook-system]] 在 `PreToolUse` 拦截含 `DROP TABLE`、`ALTER TABLE` 的命令。
- 注意 Supabase 项目属于**外部服务**，其变更不在 Worktree 隔离范围内 —— [[desktop-execution-env]] 的工作树只隔离本地文件系统，不隔离远端数据库。[inferred]

### 与其它能力的配合

- **Spec 驱动**：涉及数据库设计的需求先用 `/spec` 产出设计方案与验收标准，审核后再执行，避免 Agent 直接动 Schema。见 [[desktop-spec-driven]]。
- **知识引擎**：连接后的 Schema 信息与 Repo Wiki / 知识卡片互补 —— 前者是运行时真实结构，后者是代码库的架构与规约沉淀。见 [[desktop-knowledge-engine]]。
- **MCP 对比**：Supabase 是内建的一等公民集成（OAuth + Schema 预览 UI），而通用外部服务接入走 MCP。需要接 Supabase 之外的数据库时用 [[desktop-mcp]]。

### Desktop 与 CLI 的差异边界

Supabase 集成是 **Quest 视窗的图形化能力**（OAuth 弹窗、项目选择器、Schema 预览面板），CLI 侧没有等价的一等公民集成，需要通过 MCP Server 或直连方式接入。[inferred]

## 交叉引用

- [[desktop-quest]] — Supabase 面板所在的右侧功能区
- [[desktop-mcp]] — 接入 Supabase 之外的外部服务与数据库的通用途径
- [[desktop-spec-driven]] — Schema 变更类需求的先设计后执行流程
- [[desktop-scheduled-tasks]] — 审查面板确认数据库相关代码变更
- [[desktop-hook-system]] — 用 `PreToolUse` 拦截高危 SQL / Schema 操作
- [[desktop-execution-env]] — 工作树隔离的边界：不覆盖远端数据库
- [[desktop-knowledge-engine]] — Schema 与代码库知识沉淀的互补关系

## 来源

- raw/qoderdesktop/user-guide/quest/supabase.md [official-docs] 2026-08-15
