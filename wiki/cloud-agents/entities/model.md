# Model（模型目录）

> 列出当前账户可用的模型标识及其能力（上下文窗口、reasoning effort 档位），供创建/更新 [[agent]] 时选择 `model` 值。

## 概述

**Models API** 返回账户在当前 scene 下已启用的模型清单。每个模型标识（如 `ultimate`）可直接用作 Agent 的 `model` 字段值，也可作为 [[dream]] 的整理模型档位（`auto`/`lite`/`ultimate`）。

- 对象 `type` 为 `"model"`；`id` 即模型标识（无前缀，如 `"ultimate"`）
- 仅返回**已启用**模型（过滤上游禁用项）；响应不含内部路由、供应商、密钥或 `description`
- 目录按认证用户与服务端 scene 解析，默认 scene 为 `assistant`

## Model 对象字段

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | string | 模型标识，用作 `agent.model` |
| `type` | string | 固定 `"model"` |
| `display_name` | string | 展示名称 |
| `source` | string | `system`（系统模型）/ `user`（账号专属） |
| `is_enabled` | boolean | 是否启用可用 |
| `is_new` | boolean | 是否标记为新模型 |
| `price_factor` | number | 可选，相对价格系数 |
| `efforts` | string[] | 可选，支持的 reasoning effort：`none`/`low`/`medium`/`high`/`xhigh`/`max` |
| `default_effort` | string | 可选，上游默认 effort |
| `max_input_tokens` | integer | 最大输入上下文（token） |
| `default_context_window` | integer | 可选，未设 `model.context_window` 时的默认窗口 |
| `available_context_windows` | integer[] | 可选，可选的上下文窗口档位 |

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/models` | 列出可用模型（无查询参数；`has_more` 固定 `false`，不分页；503=目录暂不可用） |

### 实测可用模型（2026-07-21，[verified-by-api]）

GET /models 实测返回 **15 个系统模型**（`source: system`），字段 schema 与上表完全吻合：

| id | display_name | 备注 |
|----|--------------|------|
| `auto` | Auto | 默认自选（max 180000） |
| `ultimate` | Ultimate | efforts=[low…max]，default high，windows 260000/400000/1000000 |
| `performance` | Performance | efforts 可选，default medium |
| `efficient` / `lite` | Efficient / Lite | 低价位（lite price_factor=0） |
| `cmodel` | Cantus | 新模型 |
| `qmodel` / `qmodel_latest` / `qmodel_preview` | Qwen3.7-Plus / 3.7-Max / 3.8-Max-Preview | |
| `kmodel` / `kmodel_latest` | Kimi-K2.7-Code / Kimi-K3 | |
| `gm51model` | GLM-5.2 | |
| `dmodel` / `dfmodel` | DeepSeek-V4-Pro / V4-Flash | |
| `mmodel` | MiniMax-M3 | |

> 只有部分模型提供 `efforts`/`default_context_window`/`available_context_windows`（如 ultimate/performance/cmodel/kmodel_latest/gm51model/dmodel/dfmodel）；纯性能档位（auto/efficient/lite/qmodel*）只回 `max_input_tokens`。具体目录因账号/scene 而异，应以实时 GET /models 为准。

## 与 Agent 模型选型的关系

Agent 的 `model` 支持两种等价形态：
- **字符串**：`"ultimate"` — 直接用模型 ID
- **对象**：`{"id":"ultimate","effort":"high","context_window":200000}` — 同时调优 `effort`（取值须在该模型 `efforts` 内）与 `context_window`（须在 `available_context_windows` 内）

Session 响应会在嵌入 Agent 的 `agent.model` 中额外返回只读的 `effective_context_window`（已考虑 Environment 级 override）。

## 交叉引用

- [[agent]] — `model` 字段消费本目录返回的 `id`
- [[dream]] — 记忆整理的 `model` 档位（`auto`/`lite`/`ultimate`）
- [[api-conventions]] — 认证与错误约定

## 来源

- raw/cloud-agents/api/models/list.md [official-docs] 2026-08-15
- raw/cloud-agents/api/models/schemas.md [official-docs] 2026-08-15（Model 对象全字段、effort 枚举、scene 默认 `assistant`）
- raw/cloud-agents/api/agents/schemas.md（Agent model 对象）[official-docs] 2026-08-15
- [verified-by-api] 2026-07-21：GET /models 实测 15 个模型，字段 schema 全部吻合；Session 嵌入 agent.model 含 `effective_context_window` 已确认
