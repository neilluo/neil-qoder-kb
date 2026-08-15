# Better Harness（Agent 工作环境自检与修复）

> `/better-harness` 用三个互相隔离的只读子 Agent 分析你的 Loop 工程资产与真实会话记录，按五维度打分并生成可审可回的修复方案；它自己不改代码。

## 概述

Better Harness 解决的是元层问题：**不是"这段代码写得好不好"，而是"你给 Agent 配的工作环境好不好"**。它把 Rules、Skills、Hooks、MCP 配置、Custom Agents、Plugins 和历史会话记录一起当作分析对象，找出"Agent 为什么在你这个项目里表现不佳"，然后产出修复方案走 Quest 流水线执行。对以 Harness 工程为方法论的团队，这是官方给出的自检入口。

## 详细内容

### 调用方式

会话中输入 `/better-harness`。

### 分析对象：七类 Loop 工程资产

| 资产 | 说明 |
|------|------|
| **Rules** | 项目/用户规则，见 [[desktop-rules]] |
| **Skills** | 技能定义，见 [[desktop-extensions-guide]] |
| **Hooks** | 生命周期钩子，见 [[desktop-hook-system]] |
| **MCP 配置** | 外部工具接入，见 [[desktop-mcp]] |
| **Custom Agents** | 自定义子代理 |
| **Plugins** | 插件 |
| **Session Insights** | 真实会话记录中提取的行为证据 |

最后一项是它与"读一遍配置文件给建议"的根本区别：**结论有真实执行数据支撑**。

### 三个独立只读子 Agent（关键设计）

分析被拆成三条互不通信的只读线，避免结论互相污染：

1. **Agent 自定义资产** —— 只看你配了什么；
2. **真实任务会话记录** —— 只看实际跑成什么样；
3. **项目软件工程基础** —— 只看项目本身的工程化水平（测试、构建、可验证性）。

三者**只读**，保证分析过程不会顺手改坏东西。这与 [[desktop-ultra-review]] 的三视角并行是同一套"隔离视角再合并"的设计思路。

### 四步分析流程

1. 采集 Scope（统计 Rules、Skills、Custom Agents、MCPs、Memories、Hooks 的数量与分布）；
2. 三个子 Agent 并行只读分析；
3. 按五维度评估并生成详情报告；
4. 可选：创建修复方案。

### 五个评估维度

| 维度 | 关注 |
|------|------|
| **任务理解** | Agent 能否准确接住需求（Rules / Spec / 上下文是否到位） |
| **可控执行** | 执行过程是否可观察、可干预、可约束 |
| **改动验证** | 改完有没有确定性手段验证（测试、编译、Hooks 门禁） |
| **可靠交付** | 能否稳定走到提交 |
| **经验沉淀** | 经验是否回流成 Rules / Skills / Memory |

这五维恰好对应 Harness 工程的闭环：说清 → 可控 → 可验 → 可交 → 可积累。

### 详情报告的七个模块

1. Agent 工作流
2. 项目用量
3. **优先优化项**（最该先看的一节）
4. Agent 自定义
5. 证据与方法
6. **长会话待复核**（标出 **> 45 分钟** 的会话 —— 通常意味着 Agent 在原地绕）
7. 会话观察

### 修复方案的执行链路

点击创建修复方案后：

- 生成的提示词**默认以 `/harness` 开头**；
- 修复走 **Quest 流水线**执行，因此**可审查、可回退**（见 [[desktop-scheduled-tasks]]）；
- **Better Harness 本身不会自动改代码** —— 分析与执行是分离的，你有一次明确的把关机会。

### 与本知识库方法论的关系

Better Harness 的产出（优先优化项 + 长会话待复核）是 Harness 迭代的输入信号：把"Agent 在哪里反复失败"沉淀成新的 Rules / Skills / Hooks 门禁，再跑一次 `/better-harness` 看分数变化，形成外层 Loop。

### Desktop 与 CLI 的差异边界

Better Harness 是 Desktop 侧的斜杠命令，依赖 IDE 侧的会话历史与图形化报告。CLI 侧要做等价分析需自行编排 Subagent 读取会话记录（见 [[cli-subagent]]），无官方同名命令。[inferred] 但由于 Hooks / Skills / MCP 配置文件在两侧共享（见 [[desktop-hook-system]]），Desktop 侧分析出的资产问题对 CLI 侧同样适用。

## 交叉引用

- [[desktop-hook-system]] — 被分析的 Hooks 资产，也是"改动验证"维度的主要手段
- [[desktop-rules]] — 被分析的 Rules 资产，"任务理解"维度的核心
- [[desktop-extensions-guide]] — Skills / Subagent / Plugins 资产全貌
- [[desktop-mcp]] — MCP 配置资产
- [[desktop-memory]] — "经验沉淀"维度对应的 Memory 与知识卡片
- [[desktop-ultra-review]] — 同源的多视角隔离分析设计
- [[desktop-scheduled-tasks]] — 修复方案走 Quest 流水线的审查与提交
- [[cli-subagent]] — CLI 侧自行编排分析代理

## 来源

- raw/qoderdesktop/user-guide/knowledge-engine/better-harness.md [official-docs] 2026-08-15
