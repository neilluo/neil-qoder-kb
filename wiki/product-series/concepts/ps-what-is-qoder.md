# Qoder 是什么

> Qoder 产品家族定位与选型入口：面向真实工作的 Agentic 平台，覆盖软件开发、终端工作流、云端托管、日常办公与持续运行的数字岗位。

## 概述

Qoder 不止于代码补全或对话回复，而是围绕“理解任务 → 制定计划 → 调用工具 → 验证结果 → 持续迭代”的完整闭环工作。产品家族共享同一套底层能力（上下文工程、Agent 自主性、目标导向闭环），但按使用场景拆分为多个独立产品/入口，选型时应先确定“工作发生在哪里、由谁触发、是否需要人机持续交互”，再进入对应产品的权威指南。

## 详细内容

### 核心理念

| 理念 | 含义 | 在产品中的体现 |
|------|------|----------------|
| 增强上下文工程 | 为 Agent 持续提供代码、知识、规则、工具、文件、运行环境等多维上下文 | [[desktop-knowledge-engine]]、[[cli-memory-system]]、[[waker-memory]] |
| Agent 自主性 | Agent 在复杂工作流中理解意图、做出决策、调用工具并自主推进 | [[desktop-agent-mode]]、[[desktop-quest]]、[[cli-goal-system]] |
| 目标导向的闭环 | 以清晰目标和验收标准驱动，规划、执行、验证、迭代直至交付 | [[qw-task]]、[[session]]、[[cli-task-tracker]] |

### 一个产品系列，多种工作方式

| 如果你希望 | 选择 | 对应权威指南 | 第一次使用应确认的结果 |
|------------|------|--------------|------------------------|
| 在独立 AI 编程工作区中开发 | Qoder IDE（桌面版） | [[desktop-quickstart]] | 打开代码库，完成一次结合项目上下文的建议或可审查改动 |
| 在 JetBrains IDE 中继续编程 | JetBrains 插件 | [[jb-quickstart]] | 登录并完成代码建议、行间会话或 Agent 任务 |
| 在终端中处理代码库 | Qoder CLI | [[cli-quickstart]] | 理解代码库、完成一个可验证的小改动并检查结果 |
| 通过 API 运行托管 Agent | Cloud Agents | [[quickstart]] | 创建 Environment、Agent 和 Session，并收到流式事件 |
| 在手机上查看 IDE/CLI 支持的任务 | 移动端与网页版 | [[mob-app]] | 看到同一任务，并在移动端处理支持的审批 |
| 委派文档、表格、调研、浏览器或桌面任务 | QoderWork | [[qw-quickstart]] | 完成任务并获得可使用的本地文件 |
| 为持续性职责创建数字员工 | QoderWake | [[waker-quickstart]]（安装） | 创建 Waker，并完成一个范围明确的会话任务 |
| 为组织集中采购和管理 Qoder | Teams / Enterprise | [[acct-team-setup]] | 创建组织、购买席位并添加首批成员 |

> 若软件开发场景不限定 JetBrains 或终端，建议先从 Qoder IDE 开始。移动端与网页版是 IDE 和 CLI 任务的配套入口，不是独立的开发运行环境。

### 账号与成本前置检查

1. Qoder 与 Qoder CN 属于不同产品体系，账号、任务和数据不互通。
2. 首次使用自主执行类产品时，建议先安排范围较小、只读或容易撤销的任务。
3. 估算成本前，需查看适用的 Credits、价格、企业版或 Cloud Agents 计费文档。
4. 完成第一个任务后，应进入对应产品分栏继续查看用户指南、配置、API 参考和排查文档。

## 交叉引用

- [[desktop-editor]] — Qoder IDE 的编码视图入口
- [[desktop-quest]] — Quest 自主委派工作台
- [[cli-session]] — CLI 会话与运行模式
- [[qw-task]] — QoderWork 任务与本地交付物
- [[waker]] — QoderWake 数字员工
- [[product-family-overview]] — 既有产品家族架构总览
- [[quickstart]] — Cloud Agents 快速开始

## 来源

- raw/product-series/what-is-qoder.md [official-docs] 2026-08-15
- raw/product-series/quick-start.md [official-docs] 2026-08-15
