# Ultra Review（多视角代码审查）

> `/ultra-review` 启动三个视角并行审查同一批变更并合并去重，输出按 Critical / Warning / Suggestion 三档严重度分级的问题清单。

## 概述

Ultra Review 不是"再问模型一遍代码有没有问题"，而是把审查拆成三条互不干扰的独立视角并行跑，再对结果合并去重。它的价值在于覆盖单次审查容易漏掉的维度 —— 尤其是"改得对但改得不全"和"改得对但影响了别处"这两类。

## 详细内容

### 三视角并行

| 视角 | 关注点 |
|------|--------|
| **Completeness（完整性）** | 需求是否被完全覆盖，是否漏改、漏测、漏边界 |
| **Correctness（正确性）** | 逻辑、边界条件、错误处理是否正确 |
| **Impact（影响面）** | 对调用方、依赖模块、既有行为的连带影响 |

三路结果**合并去重**后统一输出，避免同一问题被重复报三遍。

### 严重度分级

| 档位 | 含义 |
|------|------|
| **Critical** | 必须修，会导致缺陷或风险 |
| **Warning** | 应该修，存在隐患或不规范 |
| **Suggestion** | 可选优化 |

### 发现门槛

只有同时满足以下三个条件的问题才会被报出，以压低噪声：

1. 问题**确实存在**（不是风格偏好）；
2. 问题**与本次变更相关**；
3. 问题**有明确的修复方向**。

### 审查范围的确定顺序

1. 优先取**未提交的变更**；
2. 没有未提交变更时**回退到最近一次 commit**；
3. 也可**显式指定**要审查的范围。

### 可用性约束

⚠️ **Quest 视窗的 Agent 模式下不可用**。Experts 模式内置"代码审查员"角色承担同类职责（见 [[desktop-experts]]）；Editor 视窗可正常调用。可用性全貌见 [[desktop-chat-modes]]。

### 与日常审查流程的配合

Ultra Review 是**提交前的深度体检**，与常规审查面板是补充关系而非替代：

| 手段 | 定位 |
|------|------|
| 审查面板（Diff + 批注） | 逐文件/逐轮看改了什么，见 [[desktop-scheduled-tasks]] |
| Editor 行为推荐卡片 Review Code Changes | 任务完成后的轻量提示，见 [[desktop-editor]] |
| **Ultra Review** | 提交前的多视角深度分析 |
| Hooks `Stop` 事件质量门禁 | 确定性拦截（编译/测试不过就不许结束），见 [[desktop-hook-system]] |

建议组合：Ultra Review 负责"发现人看不出来的问题"，Hooks 负责"机械规则必须过"。前者是概率性的，后者是确定性的。

### Desktop 与 CLI 的差异边界

Ultra Review 是 Desktop 侧的内置斜杠命令，依赖 IDE 的变更视图与 Diff 上下文。CLI 侧要达到类似效果通常靠 Skill / Subagent 组合（如挂一个 code-review Subagent，见 [[cli-subagent]] 与 [[cli-skill]]），没有官方同名的三视角并行实现。[inferred]

## 交叉引用

- [[desktop-chat-modes]] — 专用 Agent 的调用与可用性矩阵
- [[desktop-experts]] — Quest 侧由代码审查员角色替代
- [[desktop-scheduled-tasks]] — 审查面板的三种查看范围与批注、Stage、Commit
- [[desktop-editor]] — Review Code Changes 行为推荐卡片
- [[desktop-hook-system]] — `Stop` 事件质量门禁，确定性补位
- [[cli-subagent]] — CLI 侧用子代理实现审查角色

## 来源

- raw/qoderdesktop/user-guide/chat/ultra-review.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/quest/review-and-commit.md [official-docs] 2026-08-15
