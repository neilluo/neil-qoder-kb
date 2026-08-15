# SDK 模型策略与成本控制

> 模型可以固定成一个档位，也可以用 `resolveModel` 回调按 purpose 逐次动态路由（含 BYOK）；成本侧有三种统计范围（账号额度 / 单次请求 / 会话累计），字段大小写在 TS 里有陷阱。

## 概述

模型选择有两种模式：**固定模型**（`options.model` 传档位名）和**动态回调**（传 `resolveModel` 即进入该模式，每次模型请求都问一次宿主）。动态模式**没有自动降级** —— 回调超时、抛异常、返回空模型都会让整个 query 失败，兜底责任在宿主。

成本侧要分清三个统计范围，且 TS 中同名字段的大小写风格不一致，读错就拿不到值。

## 详细内容

### 固定模型档位

| 档位 | 定位 |
| --- | --- |
| `ultimate` | 能力上限最高，成本最高 |
| `performance` | 高能力，适合审查 / 复杂重构 |
| `efficient` | 便宜快，适合高频简单任务 |
| `lite` | 最轻量 |
| `auto` | 由路由决定 |
| `inherit` | （子 Agent 专用）跟随主会话模型 |

`options.fallbackModel` 可在主模型失败时切备选模型（**仅固定模式**有意义）。

运行时能力：`q.setModel()` / `client.set_model()` 切换模型；`q.getAvailableModels()` / `client.get_available_models()` 返回 `{ value, displayName, isEnabled }` 列表；`q.listByokProviders()` / `client.list_byok_providers()` 列出 BYOK 提供方。

### 动态模型策略 `resolveModel`

传入 `resolveModel` / `resolve_model`（类型 `ModelPolicyProvider`）即进入动态模式。回调入参是 `ModelPolicyContext`（含 `purpose`、会话信息、`availableModels`），返回 `ModelPolicyResult`。

`purpose` 枚举（`QoderModelPurpose`）用于**按用途路由**：

| purpose | 用途 |
| --- | --- |
| `main` | 主会话推理 |
| `subagent` | 子 Agent 推理 |
| `compact` | 上下文压缩 |
| WebFetch 相关 | 网页内容处理 |
| 图像生成相关 | 图像类任务 |

典型用法：主会话用 `performance`，`compact` 和 WebFetch 用 `efficient`，显著降本。

```typescript
options: {
  resolveModel: async (ctx) => {
    if (ctx.purpose === 'compact') return { model: 'efficient' };
    if (ctx.purpose === 'subagent') return { model: 'lite' };
    return { model: 'performance', parameters: { reasoningEffort: 'high' } };
  },
  resolveModelTimeoutMs: 800,
}
```

```python
async def resolve_model(ctx):
    if ctx.purpose == "compact":
        return {"model": "efficient"}
    return {"model": "performance"}

options = QoderAgentOptions(resolve_model=resolve_model, resolve_model_timeout_ms=800)
```

`parameters` 用 **camelCase**（`contextWindow`、`reasoningEffort`），可取值元数据来自 `ModelInfo.context_config`（见 `ModelContextConfig`）和 `ModelInfo.thinking_config`（见 `ModelThinkingConfig`）。

超时选项 `resolveModelTimeoutMs` / `resolve_model_timeout_ms` 默认 `500`（毫秒）。

**没有自动降级**（最重要的一条）：回调超时抛 `ModelPolicyTimeoutError`（带 `timeoutMs` / `timeout_ms`），回调抛异常或返回空模型也一样让 query 失败。宿主必须在回调内部 try/catch 并**始终返回一个非空 model**。

### BYOK（自带模型）

回调里返回自定义模型即可：

```typescript
return {
  model: {
    provider: 'bailian',
    model: 'qwen3.5-plus-cp',
    api_key: process.env.BAILIAN_KEY,
  },
};
```

对应类型 `CustomModel` 与 BYOK 目录类型（`listByokProviders()` 可枚举）。

### 三种成本统计范围（别混用）

| 统计内容 | TypeScript | Python | 范围 |
| --- | --- | --- | --- |
| 账号额度 + 会话用量 | `q.getUsageInfo()` | `client.get_usage_info()` | 账号与当前 CLI 会话的实时快照 |
| 单次模型请求 | `message.message.usage` | `message.usage` | 单个已完成模型请求 |
| 会话累计 | `result.total_credits`、`result.modelUsage` | `result.total_credits`、`result.model_usage` | 会话开始到该 Result |

**TS 命名陷阱**：`getUsageInfo().session` 里是 `total_credits` 和 **`model_usage`（snake_case）**，而 Result 消息里是 `total_credits` 和 **`modelUsage`（camelCase）**。Python 两处都是 snake_case。

### `getUsageInfo()` 返回字段

| 字段 | 内容 |
| --- | --- |
| `userQuota` | `total` / `used` / `remaining` / `percentage` / `unit` |
| `addOnQuota` | 加油包额度，含 `detailUrl` |
| `orgResourcePackage` | `cap` / `used` / `remaining` / `percentage` / `available` / `unit` |
| `totalUsagePercentage` | 综合使用百分比 |
| `isQuotaExceeded` | 是否已超额 |
| `userType` | 用户类型 |
| `session.total_credits` | 当前会话累计 Credits |
| `session.model_usage` | 当前会话按模型的用量明细 |

### Credits 字段语义

| 字段 | 含义 |
| --- | --- |
| `credits` | **折后** Credits（单次请求） |
| `original_credits` | **折前** Credits |
| `billable` | 该次请求是否计入账单 |
| `total_credits` | 会话累计（Result 级） |

### 兼容性与统计纪律

- Credits 字段是**可选**的 —— 缺失时**不要当 0**，应视为"未知"。
- **不要累加多条 Result 的 `total_credits`** —— 它本身就是从会话开始的累计值，累加会重复计数。
- **不要把请求级 credits 与会话累计相加**。
- **不要从 Result 的 `usage` 读请求级 Credits** —— 请求级 Credits 只在 Assistant 消息的 `usage` 里。

### 相关错误码

配额与模型相关的 Result `error_code`（完整表见 [[sdk-errors]]）：110（当日用量限制）、113（配额耗尽）、116/117/118（团队管理员 / 团队成员 / 个人 Credits 耗尽）、119（所选模型免费额度用完）、122（Billing Group Credits 上限）、100401（自定义模型认证失败）、100403（自定义模型不可用或无权访问）。

### 成本控制组合建议

1. 用 `resolveModel` 把 `compact` / WebFetch / 子 Agent 路由到 `efficient` / `lite`。
2. 给子 Agent 单独配 `model` + `effort` + `maxTurns`（见 [[sdk-extensions]]）。
3. 会话级 `maxTurns` 设硬上限，防失控探索。
4. 每轮读 Result 的 `total_credits` 做单会话预算熔断；用 `getUsageInfo().isQuotaExceeded` 做账号级熔断。
5. 高频简单任务优先固定 `efficient`，不必引入动态回调的失败面。

## 交叉引用

- [[sdk-overview]] — 模型请求在 Agent 循环里的位置
- [[sdk-io-model]] — Assistant 消息的 `usage` 与 Result 消息在哪一步到达
- [[sdk-extensions]] — 子 Agent 的 `model` / `effort` / `maxTurns` 调参顺序
- [[sdk-errors]] — 配额、模型服务与自定义模型的完整错误码表
- [[sdk-api-reference]] — `ModelPolicyProvider`、`ModelInfo`、`UsageInfo` 完整类型
- [[sdk-integration-scenarios]] — 后端服务场景的并发与成本控制
- [[cli-model]] — CLI 本体的模型档位与切换方式

## 来源

- raw/qodercli/sdk/model-policy.md [official-docs] 2026-08-15
- raw/qodercli/sdk/cost-usage.md [official-docs] 2026-08-15
- raw/qodercli/sdk/errors.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md [official-docs] 2026-08-15
