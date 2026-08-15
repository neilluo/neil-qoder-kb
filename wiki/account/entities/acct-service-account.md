# 服务账号（Service Account）

> 面向系统集成的非交互式调用主体，用于通过 OpenAPI 自动化访问组织数据。

## 概述

服务账号（Service Account，简称 SAT）是 Qoder 为系统集成场景设计的非人类身份。它通过长期 Key 换取短期 Token 的方式认证，适用于 CI/CD 流水线、数据看板同步、自动化运维等需要程序化调用 OpenAPI 的场景。服务账号功能目前处于灰度开放中。

## 详细内容

### 创建与管理

| 操作         | 说明                                                 |
| ---------- | -------------------------------------------------- |
| 创建服务账号     | 管理员在 **组织设置 > 服务账号** 创建，系统分配唯一服务账号 ID             |
| 创建 Key     | 为服务账号创建长期访问 Key，创建时仅展示一次明文，关闭后无法再查看             |
| 轮转 Key     | 生成新 Key 并替换原有 Key，旧 Key 立即失效                        |
| 吊销 Key     | 吊销后该 Key 无法继续用于身份认证                               |
| 归档服务账号     | 归档后不再用于新的 API 调用                                    |
| 获取短期 Token | 使用长期 Key 换取短期访问 Token（`ExchangeServiceToken`）       |

### 认证流程

```
1. 管理员创建服务账号 + 长期 Key
2. 集成方使用 Key 调用 ExchangeServiceToken 获取短期 Token
3. 使用短期 Token 调用 OpenAPI
```

### 与 API Key 的区别

| 维度         | API Key（PAT）              | 服务账号（SAT）                     |
| ---------- | ------------------------- | ------------------------------ |
| 创建者        | 管理员在控制台创建                  | 管理员在控制台创建                       |
| 绑定对象       | 与创建人权限等同，绑定组织              | 独立身份，不绑定个人                     |
| 认证方式       | `Authorization: Bearer <api_key>` | 长期 Key 换短期 Token             |
| 适用场景       | 人工集成、调试                     | CI/CD、自动化流水线、数据看板同步         |
| Key 轮换     | 需手动删除重建                    | 支持轮转（Rotate），旧 Key 自动失效      |
| 资源消耗       | 使用席位或共享资源包的 Credits       | **必须使用专用资源包**，不支持席位或共享资源包   |

### 专用资源包

| 属性      | 说明                                     |
| ------- | -------------------------------------- |
| 购买渠道    | 仅阿里云云市场兑换码（国内/国际）                     |
| 有效期     | 自购买日起 **1 年**，到期清零                    |
| 限额设置    | 管理员可为每个服务账号独立设置专用资源包的使用上限           |
| 默认无上限   | 关闭限额开关 = 在组织可用额度内不限制                 |
| 额度为 0   | 不允许使用任何资源                              |
| 不共享     | 不能与组织成员共享资源包混用                        |

### 审计事件

服务账号的全部生命周期操作均记录在 Enterprise 操作审计中：

| 事件                            | 说明              |
| ----------------------------- | -------------- |
| `CreateServiceAccount`        | 服务账号被创建        |
| `UpdateServiceAccount`        | 服务账号信息被修改      |
| `ArchiveServiceAccount`       | 服务账号被归档       |
| `CreateServiceAccountKey`     | Key 被创建        |
| `RotateServiceAccountKey`     | Key 被轮转        |
| `RevokeServiceAccountKey`     | Key 被吊销        |
| `ExchangeServiceToken`        | 长期 Key 换取短期 Token |

## 交叉引用

- [[acct-openapi]] — Teams OpenAPI 认证方式与端点
- [[acct-credit]] — Credits 资源体系（含专用资源包）
- [[acct-enterprise]] — Enterprise 版治理能力
- [[acct-enterprise-governance]] — 审计日志完整事件列表

## 来源

- raw/account/enterprise/service-account-credits-pack.md [official-docs] 2026-08-15
- raw/account/enterprise/audit-log.md [official-docs] 2026-08-15
- raw/account/teams/openapi.md [official-docs] 2026-08-15
