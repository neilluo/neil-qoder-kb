# Teams OpenAPI

> 面向组织管理自动化：通过 REST API 查询成员、用量与 AI 代码指标。

## 概述

Qoder Teams OpenAPI 是一组 RESTful 接口，允许组织管理员和集成方在系统外自动化查询成员管理、Credits 用量、AI 代码指标等数据。所有接口均通过 API Key 认证，数据范围限定在 Key 所属组织内。Base URL 为 `https://api.qoder.com`。

## 详细内容

### 认证方式

| 认证方式         | 适用场景        | 头部格式                                     |
| ------------ | ----------- | ---------------------------------------- |
| **API Key**  | 管理员在控制台创建   | `Authorization: Bearer <api_key>`        |
| **服务账号 Token** | SAT 长期 Key 换短期 Token | `Authorization: Bearer <short_token>` |

API Key 能力不高于创建者在组织内的权限，Key 仅在创建时展示一次明文，遗失需作废并新建。

### 通用约定

| 约定项    | 规则                                                   |
| ------ | ---------------------------------------------------- |
| 字段命名   | JSON 统一 **lowerCamelCase**（如 `organizationId`）    |
| 时间格式   | **ISO 8601 / RFC 3339**（如 `2025-01-01T00:00:00Z`），部分接口支持 Unix 毫秒 |
| 分页     | 游标分页：`maxResults`（默认 20，上限 100）+ `nextToken`      |
| 基础路径   | `/v1/organizations/{organization_id}/...`             |
| 错误格式   | `{ requestId, code, message, details }`              |

### 错误码速查

| HTTP | code                 | 说明          |
| ---- | -------------------- | ----------- |
| 400  | `BadRequest`         | 参数不合法       |
| 401  | `Unauthorized`       | Key 缺失或无效   |
| 403  | `Forbidden`          | 无权访问该组织    |
| 404  | `NotFound`           | 资源不存在       |
| 409  | `AlreadyExists`      | 资源冲突        |
| 500  | `InternalError`      | 服务端错误       |

### API 端点总览

#### 成员管理

| 方法     | 端点                                                                    | 说明               |
| ------ | --------------------------------------------------------------------- | ---------------- |
| GET    | `/v1/organizations/{org}/members`                                    | 列出成员（支持搜索/分页/含已删除） |
| GET    | `/v1/organizations/{org}/members/{member}`                           | 获取成员详情           |
| GET    | `/v1/organizations/{org}/members/statistics`                         | 成员统计（总数/计费/席位）   |
| DELETE | `/v1/organizations/{org}/members/{member}`                           | 移除成员             |
| GET    | `/v1/organizations/{org}/members/{member}/quota`                     | 成员用量（Plan/资源包/共享） |
| POST   | `/v1/organizations/{org}/members/batchGetQuota`                      | 批量查询用量（≤100）    |
| PUT    | `/v1/organizations/{org}/members/{member}/addon-cap`                 | 更新共享资源包额度上限       |
| POST   | `/v1/organizations/{org}/batchUpdateAddOnCap`                        | 批量更新额度上限（≤100）   |

#### 用量查询

| 方法  | 端点                                                                       | 说明                   |
| --- | ------------------------------------------------------------------------ | -------------------- |
| GET | `/v1/organizations/{org}/members/{member}/usage-events`                | 成员用量事件（可按来源/操作/模型过滤） |
| GET | `/v1/organizations/{org}/members/{member}/usage-summary`               | 用量汇总（按 source/operation，≤7 天） |
| GET | `/v1/organizations/{org}/usage-events`                                 | 组织级用量事件             |
| GET | `/v1/organizations/{org}/resource-packages`                            | 组织共享资源包列表           |
| GET | `/v1/organizations/{org}/seat-month-batches`                           | 席位·月余额批次（仅三方渠道）     |
| GET | `/v1/organizations/{org}/seat-month-usages`                            | 周期席位·月消耗（仅三方渠道）     |

#### AI 代码指标

| 方法   | 端点                                                                          | 说明              |
| ---- | --------------------------------------------------------------------------- | --------------- |
| GET  | `/v1/organizations/{org}/ai-code/stats/overview`                           | AI 代码统计概览（≤90 天） |
| GET  | `/v1/organizations/{org}/ai-code/stats/daily-trend`                        | 每日趋势            |
| GET  | `/v1/organizations/{org}/ai-code/stats/member-ranking`                     | 成员排名            |
| GET  | `/v1/organizations/{org}/ai-code/repos`                                   | 有 AI 活动的仓库列表    |
| GET  | `/v1/organizations/{org}/ai-code/file-extensions`                         | 文件扩展名统计         |
| POST | `/v1/organizations/{org}/ai-code-tracking/commits/detail`                 | 提交 AI 归因详情      |

#### AI 代码追踪

| 方法  | 端点                                                                          | 说明                  |
| --- | --------------------------------------------------------------------------- | ------------------- |
| GET | `/v1/organizations/{org}/ai-code-tracking/commits`                        | Commit 明细（偏移量分页）   |
| GET | `/v1/organizations/{org}/ai-code-tracking/commits/export`                 | Commit CSV 导出       |
| GET | `/v1/organizations/{org}/ai-code-tracking/changes`                        | IDE 内 AI 编辑事件明细     |
| GET | `/v1/organizations/{org}/ai-code-tracking/changes/export`                 | Change CSV 导出       |

### 用量过滤维度

| 过滤维度       | 可选值                                                                                                                             |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `sources`  | `IDE` / `CLI` / `JetBrains Plugin` / `Web` / `QoderWork`                                                                    |
| `operations` | `Inline Chat` / `Ask` / `Agent` / `Repo Wiki` / `Quest` / `Plan Mode` / `Code Review` / `Optimize Input` / `Voice Input` / `Experts` / `Image` |
| `modelTiers` | `Auto` / `Performance` / `Efficient` / `Lite` / `Ultimate` / `Vision` / `Standard` / `Premium` / `Enterprise` 等           |

### 调用示例

```bash
# 列出成员
curl -X GET "https://api.qoder.com/v1/organizations/org_xxx/members?maxResults=20" \
  -H "Authorization: Bearer <api_key>"

# 查询成员用量
curl -X GET "https://api.qoder.com/v1/organizations/org_xxx/members/member_abc/quota" \
  -H "Authorization: Bearer <api_key>"

# 组织共享资源包
curl -X GET "https://api.qoder.com/v1/organizations/org_xxx/resource-packages?status=active" \
  -H "Authorization: Bearer <api_key>"

# AI 代码统计概览
curl -X GET "https://api.qoder.com/v1/organizations/org_xxx/ai-code/stats/overview?start_date=2025-06-01T00:00:00Z&end_date=2025-06-30T23:59:59Z" \
  -H "Authorization: Bearer <api_key>"
```

### API Key 安全建议

| 建议         | 说明                                      |
| ---------- | --------------------------------------- |
| 环境变量存储     | 勿硬编码到源码或提交到 Git                      |
| 按环境拆分      | 开发/测试/生产分别创建独立 Key                 |
| 设置过期时间     | 按集成周期选择尽量短的有效期                      |
| 泄露应急       | 立即删除/停用 → 新建 Key → 通知安全负责人         |
| 最小权限       | 仅向需要调用的服务发放 Key                    |

## 交叉引用

- [[acct-service-account]] — 服务账号（SAT）认证方式
- [[acct-team]] — 团队实体（组织 ID 获取）
- [[acct-enterprise]] — Enterprise 版 OpenAPI 能力更丰富
- [[acct-rbac]] — 成员角色与权限
- [[acct-credit]] — Credits 体系（用量查询基础）
- [[api-conventions]] — Cloud Agents API 约定（同类规范）

## 来源

- raw/account/teams/openapi.md [official-docs] 2026-08-15
- raw/account/teams/openapi/conventions.md [official-docs] 2026-08-15
- raw/account/teams/openapi/get-api-key.md [official-docs] 2026-08-15
- raw/account/teams/openapi/api-key-security.md [official-docs] 2026-08-15
- raw/account/teams/openapi/members.md [official-docs] 2026-08-15
- raw/account/teams/openapi/usage.md [official-docs] 2026-08-15
- raw/account/teams/openapi/ai-code-metrics.md [official-docs] 2026-08-15
