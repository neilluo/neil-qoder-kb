# Qoder Desktop 模型体系

> 五档模型池 + 九个指定模型 + 自定义模型（BYOK）三层供给，配合上下文窗口与思考强度参数，决定 Desktop 每次调用的能力与 Credits 成本。

## 概述

Desktop 的模型选择不是单一下拉框，而是三层结构：**模型池（Tier）** 按能力/成本分五档并支持智能路由；**指定模型** 让你锁定具体型号；**自定义模型（BYOK）** 用你自己的服务商 API Key 结算。成本以倍率（×）形式作用于 Credits 消耗，选型直接决定账单。

## 详细内容

### 五档模型池

| 档位 | 倍率 | 定位与注意事项 |
|------|------|---------------|
| **智能路由 Auto** | ~1.0× | 按任务复杂度自动选模型，默认推荐 |
| **极致 Ultimate** | ~1.6× | 最强能力，复杂重构 / 疑难排查 |
| **性能 Performance** | ~1.1× | 能力与成本平衡 |
| **经济 Efficient** | ~0.3× | 大批量、低复杂度任务 |
| **轻量 Lite** | **免费** | 有日/月额度限制；**高峰期慢**、**不支持多模态** |

- **无 Credits 时仅 Lite 可用**。触发"已达使用上限"提示时切到 Auto 等档位，或升级订阅。
- **Experts 模式只能选 Auto（1.0×）或 Ultimate（1.6×）** —— 专家团里每个角色单独指定，见 [[desktop-experts]]。

### 九个指定模型

| 模型 | 倍率 | 备注 |
|------|------|------|
| Qwen3.8-Max | 0.5× | 2.4T 参数 |
| Qwen3.7-Max | 0.5× | — |
| Qwen3.7-Plus | 0.1× | 极低成本 |
| DeepSeek-V4-Pro | 0.5× | — |
| DeepSeek-V4-Flash | 0.1× | 极低成本 |
| GLM-5.2 | 0.6× | — |
| Kimi-K3 | 0.8× | 2.8T 参数 |
| Kimi-K2.7-Code | 0.3× | 带 **Fast 开关**：开启后约 6× 速度、倍率变 0.6× |
| MiniMax-M3 | 0.2× | **1M 上下文** |

### 可调参数

| 参数 | 取值 | 影响 |
|------|------|------|
| 上下文窗口 | **200K / 400K / 1M** | 越大越能吃长上下文，但成本与延迟上升 |
| 思考强度 | `low` / `medium` / `high` / `xhigh` / `max` | 推理深度；复杂问题提高、简单问题降低以省 Credits |

默认会话上下文窗口为 200K，接近上限时由智能上下文控制自动压缩，见 [[desktop-context-engineering]]。

### 自定义模型（BYOK）

- **仅个人版可用**。
- 支持供应商：阿里云百炼、DeepSeek、智谱、Kimi、MiniMax、小米 MIMO。
- 计费：自定义模型由**服务商 API 直接结算，不占用 Qoder Credits**。
- ⚠️ **例外**：**Repo Wiki 使用固定模型、独立计费、消耗 Qoder Credits** —— 即使你全程用 BYOK，生成 Repo Wiki / 知识卡片仍会扣 Credits。见 [[desktop-knowledge-engine]]。

### 选型经验

| 场景 | 建议 |
|------|------|
| 日常编码 | Auto |
| 大规模重构、疑难 bug | Ultimate + 思考强度 `high`/`max` |
| 批量机械改动（改注释、批量重命名） | Efficient 或 DeepSeek-V4-Flash / Qwen3.7-Plus（0.1×） |
| 超长文件 / 全仓分析 | MiniMax-M3（1M 上下文，0.2×） |
| 追求出码速度 | Kimi-K2.7-Code + Fast（0.6×，约 6× 速度） |
| 响应慢排查 | 换档位对比响应速度，见 [[desktop-troubleshooting]] |
| 没有 Credits | Lite（注意不支持多模态、高峰慢） |

### Desktop 与 CLI 的差异边界

模型池与倍率体系是账号级能力，Desktop 与 CLI 共享同一套 Credits 账本；差异在**选择入口与作用域**：Desktop 提供输入框内的档位/模型下拉、Experts 的按角色模型绑定、Subagent frontmatter 的 `model` 字段与 Quest 的 Setting → Agents → Change Model。CLI 侧见 [[cli-model]]。多模态相关能力（截图感知、图片附件）在 Lite 档不可用，这对依赖 [[desktop-browser-agent]] 与 [[desktop-computer-use]] 的任务是硬约束。

## 交叉引用

- [[desktop-context-engineering]] — 200K 窗口、Compact Chat 与上下文引用
- [[desktop-experts]] — Experts 模式的两档模型限制
- [[desktop-knowledge-engine]] — Repo Wiki 固定模型 + 独立计费的例外
- [[desktop-extensions-guide]] — Subagent 的 `model` 字段与图形化换模型入口
- [[desktop-troubleshooting]] — 用换模型档位定位响应慢与额度上限
- [[cli-model]] — CLI 侧模型选择
- [[acct-credit]] — Credits 口径与倍率如何折算成账单

## 来源

- raw/qoderdesktop/user-guide/chat/model-tier-selector.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/chat/custom-models.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/experts-mode.md [official-docs] 2026-08-15
- raw/qoderdesktop/troubleshooting/common-issue.md [official-docs] 2026-08-15
