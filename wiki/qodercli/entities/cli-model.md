# CLI Model — 模型与推理强度

> 三个标签页（Default 分级 / New Models 前沿模型 / Custom 自备 Key）+ 三类参数（上下文窗口 / 思考强度 / Fast），**Credit 倍率从免费到 1.6× 相差极大**，选型比调参更影响成本。

## 概述

`/model` 打开选择界面：`↑`/`↓` 选择，`Tab` 切标签页，`Enter` 确认，`Esc` 关闭。**选择结果自动保存到 `~/.qoder/settings.json`**，下次启动沿用。

三条选型主线：日常用 **Auto**；明确想验证某个模型走 **New Models**；有厂商订阅走 **Custom**。

## 详细内容

### 分级模型（Default）：五档

| 级别 | 说明 | 适用场景 | Credit 倍率 |
| --- | --- | --- | --- |
| **智能路由 Auto** | 智能选择最适合的模型 | 大部分日常开发，**建议默认** | ~1.0× |
| **极致 Ultimate** | 专家级深度推理 | 复杂系统设计、高难度分析 | **~1.6×** |
| **性能 Performance** | 高级推理、高质量输出 | 核心功能实现、架构设计、重构 | ~1.1× |
| **经济 Efficient** | 标准推理、高性价比 | 基础代码生成、单元测试、日常问答 | **~0.3×** |
| **轻量 Lite** | 基础推理 | 快速验证、快问快答 | **免费** |

> **Lite 仅 Team 版可用**，高峰期可能响应较慢，**暂不支持多模态问答**。

同一个中等复杂度编码任务的实测消耗示例：Auto 10 Credits / Ultimate 20 / Performance 11 / Efficient 3 / Lite 0。

**Efficient 与 Performance 的倍率差近 4 倍**——单元测试、日常问答这类任务用 Performance 是纯浪费。倍率概念（Price Factor）见 [[cli-glossary]]。

### 前沿模型（New Models）

> 可选模型、简介、倍率与支持的参数**随服务端列表更新，以 `/model` 界面和 `--list-models` 输出为准**。目前只开放部分模型直接选择。

| 模型 | 简介 | 倍率 |
| --- | --- | --- |
| Qwen3.8-Max-Preview | Qwen 最新基座，2.4T 参数，软件工程/办公/深度推理领先 | 0.5× |
| Qwen3.7-Max | Agentic 能力全面跃迁，可自主完成长程复杂任务 | 0.5× |
| Qwen3.7-Plus | 推理、效率与多模态全面跃迁 | **0.1×** |
| DeepSeek-V4-Pro | 复杂推理、代码生成、工程任务卓越 | 0.5× |
| DeepSeek-V4-Flash | 速度快、成本低、能力均衡 | **0.1×** |
| GLM-5.2 | 复杂系统工程与长程任务 | 0.6× |
| Kimi-K3 | Kimi 最强，2.8T 参数 | 0.8× |
| Kimi-K2.7-Code | 长上下文编码专用，精准指令遵循 | 0.3× |
| MiniMax-M3 | 原生多模态 + **1M 上下文深度** | **0.2×** |

**Kimi-K2.7-Code** 的 **Fast** 开关：响应速度约提升至 **6×**，倍率从 **0.3× 上调到 0.6×**——这是全表唯一明确给出速度/成本兑换比的模型。

倍率仅供参考，实际以届时生效的营销活动为准。

### 自定义模型（Custom / BYOK）

**适用版本：个人版。** 支持的供应商：**阿里云百炼、DeepSeek、智谱、Kimi、MiniMax、小米 MIMO**。

添加流程：`/model` → **Custom** 标签页 → `Add custom model...` → Provider → 模型类型 → 具体模型 → 填 API Key → 验证通过自动保存。删除：在 Custom 页选中后按 **`d`**。

### 三类参数

**上下文窗口**——`/context-window` 打开面板：

| 选项 | 说明 |
| --- | --- |
| 200K | 标准，满足大多数任务 |
| 400K | 更大代码库或较长对话 |
| 1M | 超大规模项目 |

**思考强度**——`/effort`，五档：

| 选项 | 说明 |
| --- | --- |
| `low` | 最少推理，响应最快 |
| `medium` | 适中 |
| `high` | 深入推理，适合复杂任务 |
| `xhigh` | 深度分析，高难度问题 |
| `max` | 最大推理深度 |

```text
/effort high
/effort auto --session-only
/effort off
```

> **默认保存到 `~/.qoder/settings.json`；加 `--session-only` 仅本次会话生效。**

**Fast 模式**——`/fast on`，优先响应速度，Credit 消耗可能变化。

### 哪些模型支持哪些参数

| 支持范围 | 模型 |
| --- | --- |
| 上下文窗口 + 思考开关 + 思考强度 | Ultimate、Performance、DeepSeek-V4-Pro、DeepSeek-V4-Flash、GLM-5.2 |
| 上下文窗口 + 思考开关 | Qwen3.8-Max-Preview、Qwen3.7-Max、Qwen3.7-Plus |
| 仅上下文窗口 | MiniMax-M3、Kimi-K3 |
| 仅 Fast 模式 | Kimi-K2.7-Code |

`/effort` 对只支持上下文窗口的模型无效——面板只显示当前模型实际支持的选项。

### 命令行指定（仅本次会话）

```bash
qoder --model efficient
qoder --model auto
qoder --reasoning-effort high
qoder --context-window 400000
qoder --list-models        # 无界面输出账号可用模型，适合脚本
```

`--list-models` 是脚本里做模型可用性探测的唯一手段，见 [[cli-scripting]]。

### 与其他机制的联动

| 机制 | 关联 |
| --- | --- |
| Subagent | `model: inherit`（默认）/ `auto` / `lite` / `efficient` / `performance`，`effort` 同五档 + 正整数。见 [[cli-subagent]] |
| Plan 阶段路由 | `general.plan.modelRouting` 默认 `true`，Plan 与实现阶段自动切换模型。见 [[cli-plan-mode]] |
| 配置项 | `model.*` 全表见 [[cli-config-scope]] |
| 成本观测 | `/usage` 看 Credits 消耗，见 [[cli-insights-usage]] |

## 交叉引用

- [[cli-insights-usage]] — Credits 额度、告警阈值与用量观测
- [[cli-glossary]] — Price Factor、Default Models 五档、Thinking Efforts 五档的官方定义
- [[cli-config-scope]] — `model.*` 与 `general.plan.modelRouting` 配置项
- [[cli-subagent]] — Subagent 的 `model` / `effort` 字段
- [[cli-plan-mode]] — Plan/实现阶段的模型自动路由
- [[cli-authentication]] — Custom 模型的 API Key 与账号认证
- [[cli-scripting]] — `--list-models` / `--model` 在脚本中的用法
- [[cli-loop-system]] — 长循环任务的模型与预算权衡
- [[cli-troubleshooting]] — 模型不可用、参数不生效的排查
- [[cli-reference-index]] — `/model` `/effort` `/fast` `/context-window` 速查

## 来源

- raw/qodercli/model.md [official-docs] 2026-08-15
- raw/qodercli/custom-models.md [official-docs] 2026-08-15
- raw/qodercli/glossary.md [official-docs] 2026-08-15
