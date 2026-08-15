# 企业治理（Enterprise Governance）

> Enterprise 版独有的审计、模型管控、市场管控与知识库管控四大治理支柱。

## 概述

Enterprise 版在 Teams 基础上提供四大治理能力：操作审计（可追溯的管理操作记录）、模型策略管控（控制成员可用的 AI 模型范围）、私有能力市场（插件/Skill 统一下发）和企业知识中心（团队知识采集与共享）。这些能力使企业能够在保障安全合规的同时最大化团队 AI 生产力。

## 详细内容

### 一、操作审计

**可见范围**：仅 Enterprise Admin 可见，Member 不可见。

**记录内容**：管理控制台和 OpenAPI 的管理操作元数据与配置变更摘要，包括成功操作和失败尝试。

**不记录内容**（保护用户隐私）：

| 不记录的类型             |
| ------------------ |
| 用户 Prompt          |
| 模型响应               |
| 代码片段、Diff、文件内容    |
| 终端命令和终端输出          |
| IDE/CLI/Agent 执行过程 |
| MCP 工具调用参数        |
| Token/API Key/密钥/证书明文 |

敏感配置仅记录状态变化（created/updated/deleted/revoked），不展示明文。

**事件分类汇总**：

| 类别       | 事件数 | 关键事件示例                                                       |
| -------- | --- | ------------------------------------------------------------ |
| 组织设置     | 4   | CreateOrganization / UpdateOrganizationInfo / DeleteOrganization / BindOrganization |
| 域名验证     | 3   | AddEmailDomain / DeleteEmailDomain / VerifyEmailDomain      |
| 身份验证     | 5   | CreateSAMLConfig / UpdateSAMLConfig / DeleteSAMLConfig / EnableSAMLConfig / DisableSAMLConfig |
| 成员管理     | 4   | CreateMember / UpdateMember / RemoveMember / MemberLogin     |
| 邀请管理     | 10  | InviteMember / AcceptInvitation / RevokeInvitation / InviteMemberByEmail 等 |
| 用户组      | 8   | CreateGroup / UpdateGroup / DeleteGroup / AddGroupMember / RemoveGroupMember / CreateGroupPolicy 等 |
| 模型       | 2   | UpdateBuiltinModelPolicy / UpdateBuiltinModelAutoEnablePolicy |
| 安全策略     | 1   | UpdateRepositorySecurityPolicy                              |
| IM 频道    | 2   | EnableIMChannelConfig / DisableIMChannelConfig               |
| 用量与限额    | 4   | UpdateMemberUsageLimit / UpdateBillingGroupUsageLimit / UpdateSharedResourcePackageDefaultLimit / ExportUsageReport |
| 订阅与席位    | 11  | CreateSubscription / CancelSubscription / AssignSeatAllocation 等 |
| 服务账号     | 7   | CreateServiceAccount / CreateServiceAccountKey / RotateServiceAccountKey / ExchangeServiceToken 等 |

### 二、模型策略管控

管理员通过 **模型管理** 页面控制成员可用的官方模型范围。

**管控维度**：

| 维度         | 说明                                            |
| ---------- | --------------------------------------------- |
| 模型分组       | 通用模型档位 / 专家团模式 / QoderWork 模型，按入口分组管理         |
| 可用范围       | 全部成员可用 / 指定分组可用 / 全部成员不可用                     |
| 新模型独立管控    | 新上线的试用模型可逐个设置可用范围，不影响正式档位                 |
| 自动启用策略     | 控制新增官方模型是否默认对成员可用（`UpdateBuiltinModelAutoEnablePolicy`） |

**模型系列**（新模型区域）：

| 系列                | 说明           |
| ----------------- | ------------ |
| Cantus            | Cantus 系列    |
| Qwen Max (Latest) | Qwen Max 最新  |
| Qwen Max (Stable) | Qwen Max 稳定  |
| Qwen Plus         | Qwen Plus 系列 |
| Kimi / Kimi Code  | Kimi 系列      |
| GLM               | GLM 系列       |
| DeepSeek Pro/Flash | DeepSeek 系列  |
| MiniMax           | MiniMax 系列   |

> 不建议将所有官方模型设为不可用，可能导致部分客户端无可选模型。可用范围调整存在约 10 分钟缓存延迟。

**代码仓库安全策略**（`UpdateRepositorySecurityPolicy`）：控制代码仓库安全等级、可用模型范围和默认策略。

### 三、私有能力市场（Marketplace）

管理员通过专属市场（Private Marketplace）管理和分发插件与技能。

**核心概念**：

| 概念     | 说明                                        |
| ------ | ----------------------------------------- |
| 技能     | 面向特定任务的可复用能力（代码审查、测试生成等）                 |
| 插件     | 可安装能力包，可含技能/命令/MCP 服务器；在 QoderWork 展示为专家套件 |
| 集合     | 专属市场管理单元，组织同类插件或技能                        |
| 下发     | 管理员将集合中的插件/技能推送给成员                        |

**下发配置**：

| 下发范围   | 说明                    |
| ------ | --------------------- |
| 未下发    | 不通过管理员下发；成员可自助安装     |
| 全员下发   | 下发给组织内所有成员            |
| 分组下发   | 下发给指定成员分组             |

| 下发策略   | 说明                |
| ------ | ----------------- |
| 客户端可配置 | 成员可查看并配置          |
| 强制开启   | 展示并保持启用           |
| 静默启用   | 不展示但后台启用          |

**市场可见范围 vs 下发范围**：市场可见范围控制集合（成员能否在 QoderWork 发现）；下发范围控制单个内容（成员是否收到推送）。

**上传要求**：
- 插件 ZIP 根目录需包含 `.qoder-plugin/` 目录
- 技能 ZIP 根目录需包含 `SKILL.md` 文件

### 四、企业知识中心

**知识来源**（仅 Qoder IDE 客户端生成）：

| 类型        | 说明                                      |
| --------- | --------------------------------------- |
| RepoWiki  | 基于代码仓库自动生成的工程 Wiki                     |
| 知识卡片      | 从代码仓库/spec/对话/commit message 等抽取的原子知识单元 |
| 记忆卡片      | 基于成员与 Qoder 对话历史沉淀的团队知识                 |

**管理要点**：
- 默认关闭，需管理员在「知识库配置」开启「团队知识采集」
- 按仓库与分支组织内容
- 端侧同步开关默认开启；关闭企业知识中心后数据仅保留有限时间

**QMind 知识库**（独立于企业知识中心的个人级能力）：
- 笔记本为单位，支持文件/网页/RepoWiki 三类数据源
- 编译产物：Wiki + 知识卡片
- 支持知识检索、定时任务、自定义 Prompt、Skill 消费

## 交叉引用

- [[acct-enterprise]] — Enterprise 实体与独有能力清单
- [[acct-service-account]] — 服务账号审计事件
- [[acct-team]] — 团队基础治理能力
- [[skill]] — Cloud Agents 技能实体
- [[cli-plugin]] — CLI 插件实体

## 来源

- raw/account/enterprise/audit-log.md [official-docs] 2026-08-15
- raw/account/enterprise/models.md [official-docs] 2026-08-15
- raw/account/enterprise/marketplace.md [official-docs] 2026-08-15
- raw/account/enterprise/knowledge-base.md [official-docs] 2026-08-15
- raw/account/enterprise/qmind.md [official-docs] 2026-08-15
