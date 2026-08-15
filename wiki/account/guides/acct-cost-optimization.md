# 省 Credits 的实操策略

> 从方案选择、模型档位、资源池管理到用量监控，系统性降低 Credits 消耗。

## 概述

Credits 是 Qoder 的核心资源消耗单位。不同操作模式消耗差异巨大（Ask 模式 ~3-4 Credits/请求 vs Quest Experts ~75 Credits/请求），合理选择方案层级、控制模型档位、管理资源池优先级并设置用量限额，可以显著降低组织整体支出。

## 详细内容

### 策略 1：选择合适的方案层级

| 场景                    | 推荐方案    | 理由                                      |
| --------------------- | ------- | --------------------------------------- |
| 偶尔使用代码补全               | 体验版     | 免费，基础模型足够                              |
| 日常开发 + 轻量 Agent       | Pro     | 20 USD/月，2000 Credits 满足大部分场景           |
| 重度 Agent 自主编码           | Pro+    | 60 USD/月，6000 Credits，Agent 请求多时更划算  |
| 频繁 Quest + Experts      | Ultra   | 200 USD/月，20000 Credits，单次 Quest 就 ~50-75 |

**升级时机**：升级时未用完的 Credits 自动结转为附加包保留原到期日，不浪费。可在 Credits 频繁不足时果断升级。

### 策略 2：控制模型档位消耗

不同操作的 Credits 消耗差异（以 200K 上下文为例）：

| 操作                  | Credits/请求 | 消耗倍率（相对于 Ask） |
| ------------------- | ---------- | ----------- |
| Editor - Ask        | ~4         | 1x          |
| Editor - Agent      | ~12        | 3x          |
| Quest - Agent       | ~50        | 12.5x       |
| Quest - Experts     | ~75        | 18.75x      |

**建议**：
- 简单问答优先使用 Ask 模式，避免直接启动 Agent
- Quest 任务评估复杂度后再决定是否使用 Experts 模式
- Enterprise 管理员可通过模型管控限制高消耗模型的可用范围

### 策略 3：优化上下文窗口

| 上下文窗口    | Ask 模式消耗 | Agent 模式消耗 |
| -------- | -------- | ---------- |
| 50K      | ~3 Credits | ~7 Credits |
| 200K     | ~4 Credits | ~12 Credits |

**建议**：
- 不需要大量上下文时，选择 50K 窗口可节省约 25-40% 的 Credits
- 定期清理不必要的对话历史，减少上下文积累

### 策略 4：资源池优先级管理

Credits 消耗按到期时间排序，最先到期的优先使用：

```
1. Plan Credits（订阅包含） → 最先消耗（周期结束清零）
2. 个人资源包（1 个月有效）   → 其次消耗
3. 组织共享资源包（1 年有效）  → 最后消耗
```

**建议**：
- Plan Credits 最先到期，优先消耗是正确的
- 个人资源包有效期短（1 个月），在 Plan Credits 用尽后自动衔接
- 组织共享资源包有效期长（1 年），作为长期储备

### 策略 5：组织级用量管控

| 管控手段              | 适用版本              | 效果                   |
| ----------------- | ----------------- | -------------------- |
| 成员共享资源包限额         | Teams / Enterprise | 防止单个成员过度消耗共享资源       |
| 个人用量上限            | Enterprise        | 控制成员周期可用 Credits 总量  |
| 计费组周期用量上限         | Enterprise        | 控制团队/部门总消耗         |
| 模型可用范围            | Enterprise        | 限制高消耗模型的可用人群        |
| 用量监控（OpenAPI）     | Teams / Enterprise | 定期拉取用量数据，发现异常消耗     |

**限额设置建议**：
- 新成员默认限额建议 1000-2000 Credits，根据实际使用调整
- 核心开发者可适当提高限额
- 临时项目成员可设置较低限额

### 策略 6：利用 AI 代码指标优化效率

通过 OpenAPI 定期拉取 AI 代码指标，分析团队 AI 使用效率：

```bash
# 查看组织 AI 代码占比
curl -X GET "https://api.qoder.com/v1/organizations/{org}/ai-code/stats/overview?start_date=...&end_date=..." \
  -H "Authorization: Bearer <api_key>"
```

**分析维度**：
- AI 代码占比过低 → 成员可能未充分利用 AI，需培训
- AI 代码占比过高 → 可能过度依赖 AI，需评估代码质量
- 成员排名 → 识别高效用户，推广最佳实践

### 策略 7：兑换码购买策略（云市场渠道）

| 购买方式   | 优惠        | 适用场景         |
| ------ | --------- | ------------ |
| 月付兑换码  | 无折扣       | 短期项目、灵活调整    |
| 年付兑换码  | 下单时获得折扣优惠 | 长期稳定团队、预算锁定  |

**注意**：
- 年付额度按月分 12 期返还，每期 3 个月有效期
- 购买后不可转让、不可退款
- 兑换码仅可在兑换码创建的组织内使用

## 交叉引用

- [[acct-credit]] — Credits 积分体系详解
- [[acct-billing-model]] — 计费模型与方案对比
- [[acct-openapi]] — 用量监控 API
- [[acct-team]] — 团队资源池管理
- [[acct-enterprise]] — Enterprise 版用量管控能力
- [[cli-model]] — CLI 模型选择与消耗

## 来源

- raw/account/credits.md [official-docs] 2026-08-15
- raw/account/pricing.md [official-docs] 2026-08-15
- raw/account/teams/shared-add-on-credits.md [official-docs] 2026-08-15
- raw/account/enterprise/pricing.md [official-docs] 2026-08-15
- raw/account/teams/openapi/usage.md [official-docs] 2026-08-15
