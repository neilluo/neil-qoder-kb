# Credits（积分）

> Qoder 的统一资源计量单位，用于衡量 AI 模型调用消耗的计算资源。

## 概述

Credits 是 Qoder 所有高级 AI 模型操作的资源配额。每次调用高级模型（Editor Ask/Agent、Quest、Experts、Repo Wiki、知识卡片等）都会消耗 Credits，实际消耗取决于任务复杂度和所用模型。Credits 耗尽后系统自动降级为基础模型（有每日上限）。

## 详细内容

### 消耗参考

| 功能                  | 50K 上下文窗口       | 200K 上下文窗口       |
| ------------------ | --------------- | ---------------- |
| Editor - Ask 模式    | ~3 Credits/请求   | ~4 Credits/请求    |
| Editor - Agent 模式  | ~7 Credits/请求   | ~12 Credits/请求   |
| Quest - Agent 模式   | /               | ~50 Credits/请求   |
| Quest - Experts 模式 | /               | ~75 Credits/请求   |
| 知识中心 - Repo Wiki   | /               | ~50 Credits/仓库   |

### Credits 来源

| 来源类型          | 说明                                              |
| ------------- | ----------------------------------------------- |
| **Plan Credits** | 订阅方案包含的 Credits，当前周期内有效，周期结束归零              |
| **Credit Purchase** | 个人资源包购买的 Credits，自购买日起 1 个月有效                 |
| **Bonus Credits** | 活动赠送的 Credits                                   |
| **席位配额（团队）**   | Teams 版每席位每月 3000 Credits                    |
| **组织共享资源包**     | 管理员购买，组织成员共享，自购买/兑换日起 1 年有效              |

### 消耗优先级（多级资源池）

系统统一按**到期时间**排序消耗，最先到期的优先使用。同类多资源包中：

```
1. 订阅计划包含的资源（Plan Credits）
2. 个人资源包（Add-on Credits）
   ↑ 以上优先消耗，先扣最先到期的
3. 组织共享资源包（Shared Add-on Credits）
   ↑ 最后消耗，先扣最先到期的
```

### 扣减规则

- **优先消耗最先到期的 Credits**
- **失败请求不扣减**：模型调用失败时不扣减 Credits，仅在成功时计费
- **Credits 用尽后**：自动切换为基础模型，基础模型有每日使用上限
- **升级保留**：升级方案时，当前未使用的 Credits 自动结转为附加包，保留原到期日

### 个人方案 Credits 配额

| 方案     | 月费          | 月度 Credits |
| ------ | ----------- | ---------- |
| 体验版    | 免费          | 基础模型（受限）  |
| Pro    | 20 USD/月    | 2,000      |
| Pro+   | 60 USD/月    | 6,000      |
| Ultra  | 200 USD/月   | 20,000     |

### 个人资源包

| 属性    | 说明                       |
| ----- | ------------------------ |
| 价格    | 20 美元 / 1,500 Credits   |
| 购买步长  | 以 1,500 Credits 递增      |
| 有效期   | 自购买日起 **1 个月**，到期清零    |
| 退款    | **不支持退款**                |
| 叠加    | 可同时持有多个资源包，有效期独立计算     |

### 组织共享资源包

| 属性    | 说明                                 |
| ----- | ---------------------------------- |
| 价格    | 40 美元 / 3,000 Credits（一次性购买，可多次叠加） |
| 有效期   | 自购买或兑换之日起 **1 年**，到期清零           |
| 退款    | 购买后不支持退款，不可转让                    |
| 成员限额  | 管理员可为每个成员设置共享资源包的使用上限           |

### 服务账号专用资源包

仅供服务账号（Service Account）使用，不支持使用组织席位或共享资源包的 Credits。

| 属性    | 说明                          |
| ----- | --------------------------- |
| 购买渠道  | 仅通过阿里云云市场兑换码购买              |
| 有效期   | 自购买日起 **1 年**，到期清零         |
| 限额设置  | 管理员可为每个服务账号设置专用资源的使用上限     |
| 灰度开放中 | 目前仅灰度范围内组织可用               |

### Credits 日志与查看

- **IDE 内**：右下角 Credits 用量按钮
- **官网**：头像 > Settings > Usage
- **Credits 日志**：记录获取历史（Plan Credits / Credit Purchase / Bonus Credits），含生效日期和到期日期

> 日志中的到期日期为发放时的初始预估值，升级等操作可能导致实际到期日提前。

## 交叉引用

- [[acct-billing-model]] — 订阅计费模型与方案升降级规则
- [[acct-team]] — 团队席位与 Credits 配额关系
- [[acct-enterprise]] — Enterprise 版共享资源包与服务账号资源包
- [[acct-service-account]] — 服务账号专用资源包
- [[acct-cost-optimization]] — 省 Credits 的实操策略
- [[cli-model]] — CLI 模型选择与 Credits 消耗

## 来源

- raw/account/credits.md [official-docs] 2026-08-15
- raw/account/pricing.md [official-docs] 2026-08-15
- raw/account/teams/shared-add-on-credits.md [official-docs] 2026-08-15
- raw/account/enterprise/service-account-credits-pack.md [official-docs] 2026-08-15
- raw/account/enterprise/pricing.md [official-docs] 2026-08-15
