# 企业版（Enterprise）

> Qoder 最高层级的组织版本，在 Teams 基础上增加群组、计费组、模型管控、专属市场、审计等企业治理能力。

## 概述

Enterprise 是 Qoder 面向大型企业的组织版本，包含 Teams 的全部功能，并额外提供基于群组的权限与计费管理、多维度模型策略管控、插件/Skill 统一下发、私有能力市场、操作审计和优先服务支持。Enterprise 与 Teams 版本独立隔离，不支持平滑升降级。

## 详细内容

### Enterprise 独有能力清单

| 能力域       | 功能                   | 说明                                                       |
| --------- | -------------------- | -------------------------------------------------------- |
| **群组与计费组** | 用户组                  | 成员功能授权分组，一个成员可加入多个群组                                   |
|           | 计费组                  | Credits 消耗归因、组级用量上限、CSV 导出；一个成员最多属于一个计费组              |
|           | `Unassigned` 组      | 系统内置未分配计费组，收纳未显式分配的成员，不可改名/删除/设限额                       |
| **模型管控**    | 官方模型可用范围             | 按档位（通用 / 专家团 / QoderWork）控制全部成员 / 指定分组 / 全部不可用       |
|           | 新模型试用管控             | 为每个新上线模型单独设置可用范围                                       |
|           | 代码仓库安全策略            | 更新代码仓库安全等级、可用模型范围和默认策略                                 |
| **专属市场**    | 集合管理                 | 以集合（Collection）为单位组织插件和技能，控制市场可见范围                    |
|           | 下发配置                 | 未下发 / 全员下发 / 分组下发；下发策略：客户端可配置 / 强制开启 / 静默启用          |
|           | 上传                   | 插件 ZIP 需含 `.qoder-plugin/`；技能 ZIP 需含 `SKILL.md`        |
| **操作审计**    | 审计日志                 | 仅 Admin 可见，记录管理控制台和 OpenAPI 的管理操作，不记录 Prompt/代码/密钥明文 |
| **知识库管控**   | 企业知识中心               | 聚合 RepoWiki、知识卡片、记忆卡片，按仓库与分支组织，供团队浏览搜索复用              |
|           | QMind 知识库           | 个人级笔记本，导入文件/网页/RepoWiki 编译为结构化 Wiki 与卡片              |
| **移动端与网页版** | 访问入口管控               | 管理员控制成员是否可通过移动端和网页版使用远程任务能力，两个开关默认开启                   |

### 计费组详解

| 概念         | 作用                       | 成员关系          | 影响 Credits 归因 | 可设组级限额 |
| ---------- | ------------------------ | ------------- | ------------- | ------ |
| 群组         | 功能授权分组                   | 一对多（可加入多个群组）  | 否             | 否      |
| 计费组        | Credits 归因 + 组级限额 + 导出   | 一对一（最多一个计费组） | 是             | 是      |
| `Unassigned` | 系统内置未分配组                 | 收纳未分配成员       | 是             | 否      |

**限额层级**：

| 限额类型     | 作用                          | 未配置时行为         |
| -------- | --------------------------- | -------------- |
| 个人用量上限   | 控制单个成员当前统计周期可使用的 Credits    | 成员暂时无法使用 Credits |
| 计费组周期用量上限 | 控制计费组当前统计周期总 Credits 消耗      | 不做组级限制         |

统计周期切换时，已用 Credits 从 0 重新累计，上限配置保留。

### 操作审计事件分类

审计日志按管理功能分区，覆盖以下主要事件类别：

| 类别     | 典型事件                                                                    |
| ------ | ----------------------------------------------------------------------- |
| 组织设置   | CreateOrganization / UpdateOrganizationInfo / DeleteOrganization      |
| 域名验证   | AddEmailDomain / DeleteEmailDomain / VerifyEmailDomain               |
| 身份验证   | CreateSAMLConfig / UpdateSAMLConfig / EnableSAMLConfig / DisableSAMLConfig |
| 成员管理   | CreateMember / UpdateMember / RemoveMember / MemberLogin             |
| 邀请管理   | InviteMember / AcceptInvitation / RevokeInvitation / InviteMemberByEmail |
| 用户组    | CreateGroup / UpdateGroup / DeleteGroup / AddGroupMember / RemoveGroupMember |
| 计费组    | CreateBillingGroup / UpdateBillingGroup / AssignBillingGroupMember    |
| 模型管理   | UpdateBuiltinModelPolicy / UpdateBuiltinModelAutoEnablePolicy        |
| 安全策略   | UpdateRepositorySecurityPolicy                                       |
| IM 频道  | EnableIMChannelConfig / DisableIMChannelConfig                       |
| 服务账号   | CreateServiceAccount / CreateServiceAccountKey / RotateServiceAccountKey / RevokeServiceAccountKey |
| 订阅与席位  | CreateSubscription / CancelSubscription / AssignSeatAllocation       |

### 模型管控

| 概念   | 说明                               |
| ---- | -------------------------------- |
| 官方模型 | Qoder 预置并维护的模型，成员无需配置密钥          |
| 正式档位 | 稳定模型档位（如 Auto、极致），按入口分组管理         |
| 新模型  | 新上线的试用模型系列，可能随产品更新新增/升级/下线        |

模型入口分组：
- **通用模型档位**：IDE（不含专家团）、CLI、JetBrains Plugin、QoderWake、网页版、Cloud Agents
- **专家团模式**：IDE 的专家团模式
- **QoderWork 模型**：QoderWork 客户端

> 可用范围调整存在约 10 分钟缓存延迟，保存后需等待缓存失效。

### 企业知识中心

- **知识来源**：RepoWiki、知识卡片（Knowledge Cards）、记忆卡片（Memory Cards），仅同步在 Qoder IDE 客户端生成的内容
- **默认关闭**：管理员需在「知识库配置」中开启「团队知识采集」开关
- **端侧同步**：成员 IDE 端「同步团队知识」开关默认开启；关闭企业知识中心后数据仅保留有限时间

### QMind 知识库

个人级知识管理，独立于企业知识中心。核心能力：
- **数据源**：上传文件（PDF/Word/Excel/PPT/MD/TXT/CSV/HTML/图片，单个 ≤500MB）、网页链接、RepoWiki
- **编译产物**：Wiki（成文知识）+ 知识卡片（原子知识单元）
- **知识检索**：向整个知识库提问
- **定时任务**：编译、质量检查、数据源刷新
- **自定义 Prompt**：问答 Prompt + 知识编译 Prompt
- **Skill 消费**：可通过能力市场的 QMind Skill 在 IDE 中调用

## 交叉引用

- [[acct-team]] — 团队基础实体（Teams 与 Enterprise 共有能力）
- [[acct-rbac]] — 成员角色与权限模型
- [[acct-billing-model]] — 计费规则与订阅调整
- [[acct-enterprise-governance]] — 企业治理（审计/模型/市场/知识库）概念详解
- [[acct-service-account]] — 服务账号与专用资源包
- [[acct-tier-comparison]] — 个人 vs 团队 vs 企业版对比矩阵
- [[cli-skill]] — CLI Skill 实体
- [[cli-plugin]] — CLI 插件实体

## 来源

- raw/account/enterprise/pricing.md [official-docs] 2026-08-15
- raw/account/enterprise/models.md [official-docs] 2026-08-15
- raw/account/enterprise/audit-log.md [official-docs] 2026-08-15
- raw/account/enterprise/knowledge-base.md [official-docs] 2026-08-15
- raw/account/enterprise/marketplace.md [official-docs] 2026-08-15
- raw/account/enterprise/qmind.md [official-docs] 2026-08-15
- raw/account/enterprise/mobile-and-web.md [official-docs] 2026-08-15
- raw/account/enterprise/user-group-and-billing-group.md [official-docs] 2026-08-15
