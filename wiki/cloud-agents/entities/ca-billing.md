# Cloud Agents 计费

> Cloud Agents 按 Credits 计费，消耗来自两个维度：模型调用（按 Token 折算）与沙箱运行时长（按 Session 活跃秒数计量、按小时结算）。

## 概述

Cloud Agents 不按 API 调用次数收费，而是消耗账号的 **Credits**。一次 Session 的总消耗 = 模型调用消耗 + 沙箱运行消耗，其中沙箱部分通常只占 **5%–10%**，主要成本在模型调用。存储（[[memory-store]]、[[file]]、[[skill]] 等）当前限时免费。

## 详细内容

### 两个计费维度

| 维度 | 计量方式 | 结算 |
| --- | --- | --- |
| 模型调用 | 按输入/输出 Token 折算为 Credits | 随调用发生 |
| 沙箱运行 | [[session]] 处于 `running` 活跃状态的时长，按**秒**计量 | 按**小时**结算 |

沙箱运行自 **2026-08-10 起正式收费**。`pause`、`idle`、`terminated` 状态**不计费** —— 这是控制成本的关键杠杆：任务空档期主动 pause，而不是让 Session 挂着。

### 典型消耗量级

| 任务类型 | 单次消耗 |
| --- | --- |
| 简单问答 | 1–3 Credits |
| 文档生成 | 10–15 Credits |
| 复杂任务（多轮工具调用） | 20–50 Credits |

不同 [[model]] 档位的 Token 单价不同，是消耗差异的主因。

### 限时免费项

以下存储类资源当前不计费：Memory Store 内容、Session 文件、Skill 内容、Environment 镜像层、事件历史。

### 不扣费的情况

**失败的模型调用不扣费**。但请注意：调用失败前已经发生的沙箱活跃时长仍计入沙箱维度。

### 单次调用与累计的 Credits 可观测

两个粒度的官方字段：

| 粒度 | 字段 | 说明 |
| --- | --- | --- |
| 单次模型调用 | `span.model_request_end.model_usage.credits` | 逐次归因，可在 SSE 流中累加 |
| 整个 Session 累计 | `session.usage.total_credits` | **快照值**，重复查询要覆盖而非累加 |

```json
{ "model_usage": { "credits": 1.25 } }
```

两者均**向下取整、最多 2 位小数**（`7.6681` → `7.66`），且都**只计模型调用，不含沙箱时长** —— 所以用 `total_credits` 估算账单会**偏低 5%–10%**。详见 [[event]] 与 [[session]]。

### 购买与分配

- **个人模式**：Credits 预付费。
- **Teams**：通过阿里云国际官网 / 云市场购买，再按席位分配给成员。
- **企业空间**：官方标注「即将上线」。[official-docs]

> ⚠️ 官方明确 **不建议将 PAT 用于生产环境的调度任务** —— PAT 绑定个人 Credits 池，生产调度会把个人额度打穿且难以归因。生产场景应使用 Service Account 路径（见 [[api-conventions]]）。

### 成本控制要点

1. 任务间隙 `pause` Session，不要让沙箱空转（[[session-lifecycle]]）。
2. 按任务复杂度选择 [[model]] 档位，不要默认最高档。
3. 用 `span.model_request_end.model_usage.credits` 做逐次归因，用 `session.usage.total_credits` 做 Session 级对账，定位异常消耗的 Agent。
4. 长期定时任务（[[forward-schedule]]）注意频率 × 单次消耗的乘积。

## 交叉引用

- [[session]] / [[session-lifecycle]] — `running`/`pause`/`idle` 决定沙箱计费；`usage.total_credits` 累计快照
- [[event]] — `span.model_request_end.model_usage.credits` 单次消耗归因
- [[model]] — 模型档位决定 Token 单价
- [[api-conventions]] — PAT 与 Service Account 认证路径
- [[forward-schedule]] — 定时任务的累积消耗
- [[acct-billing-model]] — 账号级订阅与 Credits 体系（account 命名空间）

## 来源

- raw/cloud-agents/billing.md [official-docs] 2026-08-15
- raw/cloud-agents/events-stream.md（`model_usage.credits`）[official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/schemas.md（`usage.total_credits` 取整与快照语义）[official-docs] 2026-08-15
