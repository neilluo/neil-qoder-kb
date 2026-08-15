# 多 Agent 并行协作实战

> 专家团（Experts Mode）不是简单堆砌智能体，而是由 Team Lead 按 DAG 拆任务、多角色独立上下文并行、人在关键决策点把关的工程交付模式。

## 概述

复杂任务超出单次 AI 对话的能力边界后，需要把任务拆成可并行的子任务，由不同角色的 Agent 在独立上下文里协同完成。典型案例显示，专家团模式可用于个人博客 16 分钟交付、PaiGit 项目 30 分钟达到可合并 main 标准、Qoder V1.0 的 50 万行代码 3 周进主分支。

## 详细内容

### Experts Mode 核心角色

| 角色 | 职责 | 典型任务 |
|------|------|----------|
| Team Lead / Leader Agent | 拆解需求、识别依赖、按 DAG 派工、人在关键决策点抛选项 | 把需求拆成 8+ 个任务，分配给不同专家 |
| 通用工程师 / 初始化专家 | 环境准备、项目初始化、依赖安装 | 搭建项目结构 |
| 后端工程师 | 数据库、API、业务逻辑 | 初始化数据库、写后端接口 |
| 前端工程师 | UI 组件、页面交互 | 实现前台/后台页面 |
| 测试工程师 / QA Tester | 端到端验证、截图留证 | 打开浏览器跑完整 CRUD 流程 |
| 代码评审员 | 找漏洞、分等级 | 安全/质量 Review |
| 调研员 / Research Agent | 调查现有代码状态、制定重构计划 | 分析项目结构写 markdown 计划 |
| 运维工程师 | 安装 MySQL 等基础设施 | 本地环境搭建 |

> ctoteam 案例：8 位专家 16 分钟完成个人博客；experts 案例：13 个“程序员”30 分钟完成 PaiGit 三个功能并行开发。

### 与单 Agent 的本质区别

| 维度 | 单 Agent | 专家团模式 |
|------|----------|------------|
| 上下文 | 单一长上下文，后半程易注意力稀释 | 每个专家独立上下文，互不挤占 |
| 并行度 | 串行执行 | 无依赖任务同时推进 |
| 决策 | 遇到选择常停下来问人 | Team Lead 处理大量中间决策，仅不可逆选择问人 |
| 模型成本 | 全程顶配模型 | 不同角色路由到最适合/最经济的模型 |
| 适用任务 | 简单、范围小、单文件 | 复杂、多步骤、前后端联动、重构 |

### 使用建议

1. **先用 Agent Mode 熟悉基础操作，再升级到 Experts Mode**
   - 简单任务开专家团是大材小用，且消耗高。

2. **复杂任务才值得组团**
   - 多模块重构、前后端联动、需要调研 + 开发 + 测试 + Review 的完整交付。

3. **随时介入，调整方向**
   - 专家团运行时，人可以随时提问、追加需求、取消不再需要的任务；Team Lead 在下一轮循环中处理。

4. **善用异构模型调度**
   - Leader/复杂决策用 Opus 等推理能力最强的模型；后端写 Java 用 GLM5；浏览器自动化测试用支持视觉的 Kimi K2.5。

5. **沉淀 Expert Skill / Team Skill**
   - 每个专家跑完一轮，经验自动沉淀成 Skill；下一轮同类任务直接复用。

### 高德/海信的工程化扩展：专家团 + SDD + Harness

- **SDD（Specification-Driven Development）**：先把人类模糊想法转化为结构化、可被 AI 精确执行的 Spec。
- **Harness Engineering**：通过上下文工程、架构约束、反馈回路、人类监督四层，让 AI 在受控环境中运行。
- 流程：设计知识库 → 处理需求 PRD → 专家团执行 → 通过 Aone MCP 等工具部署。

### 何时不建议用专家团

- 任务范围很小，单 Agent 几分钟能完成。
- 上下文非常短，不需要拆分。
- 对成本极度敏感，且任务不急迫。

## 交叉引用

- [[desktop-quest]] — Quest 自主委派工作台（专家团入口之一）
- [[cli-subagent]] — CLI 子代理系统
- [[cli-workflow-engine]] — 动态工作流引擎，可编排多 Agent
- [[cloud-agents-vs-qoderwake]] — 跨产品多 Agent 选型参考
- [[ps-legacy-codebase-playbook]] — 存量工程中的专家团落地
- [[ps-adoption-playbook]] — 团队级落地配套

## 来源

- raw/customer-cases/qoder-case-experts.md [user-reported] 2026-08-15
- raw/customer-cases/qoder-case-ctoteam.md [user-reported] 2026-08-15
- raw/customer-cases/qoder-case-5-7team.md [user-reported] 2026-08-15
- raw/customer-cases/qoder-case-amap.md [user-reported] 2026-08-15
- raw/customer-cases/qoder-case-hisense.md [user-reported] 2026-08-15
