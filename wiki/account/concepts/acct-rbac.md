# 成员与角色权限模型（RBAC）

> Qoder 组织的两层角色体系（Admin / Member）及其权限矩阵。

## 概述

Qoder 组织采用简化的两层角色模型：管理员（Admin）和成员（Member）。两者均为计费角色，各占用一个席位。Admin 拥有全部管理控制台权限和计费权限；Member 可使用订阅对应的高级功能和资源，但无法访问管理控制台。组织内至少需 2 位计费角色成员且至少 1 位 Admin。

## 详细内容

### 角色权限矩阵

| 功能                               | Admin | Member |
| -------------------------------- | ----- | ------ |
| 使用客户端                            | ✓     | ✓      |
| 使用席位 Credits 额度（仅 Teams）和高级功能    | ✓     | ✓      |
| 组织基础配置（名称、隐私模式）                 | ✓     |        |
| 身份管理配置（SSO、域名验证）                  | ✓     |        |
| 邀请成员                             | ✓     |        |
| 修改成员角色                           | ✓     |        |
| 移除成员                             | ✓     |        |
| 用量管理                             | ✓     |        |
| 模型管理（仅 Enterprise）               | ✓     |        |
| 代码库策略（仅 Enterprise）              | ✓     |        |
| 企业知识库（仅 Enterprise）              | ✓     |        |
| 扩展和市场（仅 Enterprise）              | ✓     |        |
| 度量和洞察（仅 Enterprise）              | ✓     |        |
| IM 频道管理（仅 Enterprise）           | ✓     |        |
| 操作审计（仅 Enterprise）               | ✓     |        |
| 付费和订单管理                          | ✓     |        |
| 删除组织                             | ✓     |        |

### 默认角色配置

创建组织后默认加入角色为 Member。管理员可在 **组织设置 > 成员配置 > 默认角色** 中修改。SSO 自动加入的用户将以此默认角色加入组织。

> 若默认角色为计费角色（Admin/Member），通过 SSO 加入后将立即占用席位并计费。若可用席位不足，SSO 自动添加将失败。

### 成员状态

| 状态                | 说明      |
| ----------------- | ------- |
| `ENABLED`         | 正常      |
| `DISABLED`        | 已停用     |
| `UNACTIVATED`     | 未激活     |
| `APPROVE_PENDING` | 待审批（链接邀请） |
| `APPROVE_DECLINED` | 审批拒绝   |
| `DELETED`         | 已移除     |

### 移除成员的影响

| 场景                        | 行为                                                    |
| ------------------------- | ----------------------------------------------------- |
| 成员离开组织                    | 降级为体验版，组织关联数据永久删除，不可逆                              |
| 席位占用                      | 即使移除，席位在当前计费周期内保持占用，不可再分配                          |
| 席位返还（Teams 特殊规则）        | 若成员本周期未使用任何 Credits，席位可返还并重新分配                        |
| SSO 环境                    | 必须同时从 IdP 移除用户，否则下次登录时系统自动重新加入组织                   |

### 数据度量可见范围

| 角色     | 可见范围      |
| ------ | --------- |
| Admin  | 全团队数据     |
| Member | 仅本人数据     |

### Enterprise 独有：群组与计费组

在两层角色基础上，Enterprise 版增加了群组和计费组作为辅助管理维度：

- **群组（Group）**：功能授权分组，一对多关系，不影响 Credits 归因
- **计费组（Billing Group）**：Credits 归因单位，一对一关系，支持组级限额和 CSV 导出
- **`Unassigned`**：系统内置未分配组，不可改名/删除/设限额

## 交叉引用

- [[acct-team]] — 团队实体（成员邀请与管理流程）
- [[acct-enterprise]] — Enterprise 版群组与计费组
- [[acct-billing-model]] — 席位计费与锁定规则
- [[acct-team-setup]] — 从 0 开通团队并配置成员
- [[acct-openapi]] — 通过 OpenAPI 管理成员

## 来源

- raw/account/teams/members-and-roles.md [official-docs] 2026-08-15
- raw/account/teams/analysis.md [official-docs] 2026-08-15
- raw/account/enterprise/user-group-and-billing-group.md [official-docs] 2026-08-15
