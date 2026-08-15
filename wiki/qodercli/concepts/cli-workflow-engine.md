# CLI Workflow Engine — 动态工作流

> 用一段 **JavaScript 脚本**编排多阶段、多 Agent 的后台流程；脚本本身**不能碰 shell / 文件系统 / 网络 / Node API / MCP**，所有副作用都通过子 Agent 发生，因此仍受权限、Hooks、沙箱约束。

## 概述

动态工作流把编排计划放进脚本：启动哪些子 Agent、如何划分阶段、如何合并中间结果、最终返回什么。

适用信号：**任务明显大于一次 Agent 调用**——仓库审计、深度研究、迁移规划、发版检查、跨文件扫描、需要多个独立视角再汇总的评审。

三层选型：

| 使用方式 | 适合场景 |
| --- | --- |
| **Subagent** | 单个聚焦子任务，只需把总结返回主会话 |
| **Skill** | 可复用的说明、领域知识，或主 Agent 应遵循的流程 |
| **动态工作流** | 需要多个子 Agent、多个阶段、并行分支或验证轮次的可复用编排 |

## 详细内容

### 六项能力

| 能力 | 说明 |
| --- | --- |
| 脚本化编排 | 循环、分支、阶段、中间状态都在脚本里 |
| 多 Agent 分发 | 为相互独立的工作切片启动多个子 Agent |
| 分阶段执行 | 用扫描 / 分析 / 验证 / 总结等**命名阶段**展示进度 |
| 并行或流水线 | 并发运行独立分支，或让每个条目依次经过多个阶段 |
| 后台运行 | 启动后可继续使用 CLI |
| 流程复用 | 保存为项目级 / 用户级 / 插件级 / 内置 |

### 调用方式

```text
使用动态工作流审查这个仓库的安全风险，并总结发现。
使用 deep-research 动态工作流调研这个架构决策的取舍。
运行 repo-audit 动态工作流，目标是 authentication 模块。
```

CLI 可能**为当前请求即时创建**一个工作流，也可能匹配到已有工作流直接用。**动态生成的工作流在执行前会展示计划**，你可以：运行 / 查看原始脚本 / **带反馈拒绝** / 取消。

启动后作为后台任务运行，返回**运行 ID**，在任务界面持续展示进度。

### 内置 `deep-research`：五阶段

```text
/deep-research 比较 2026 年面向消费者的 Web 应用采用通行密钥和密码时，在安全性与运维方面的取舍。
```

问题过于宽泛时，**CLI 会先问澄清问题**，再把细化后的问题传给工作流。

| 阶段 | 执行内容 |
| --- | --- |
| **Scope** | 拆解为互补的检索角度，按领域选择角度 |
| **Search** | **每个角度并行启动一个 Web 搜索 Agent**；各自按原始问题排序并排除低质量页面 |
| **Fetch** | URL 去重、抓取公开页面、评估来源质量、提取**有原文支持、可被验证或证伪**的具体论断 |
| **Verify** | **多个独立 Agent 质疑论断**。未通过交叉验证的被排除；无法完成验证的标记为**"未验证"而不是"已反驳"** |
| **Synthesize** | 合并语义重复论断、组织发现、标注置信度，生成含执行摘要、注意事项、开放问题、来源引用的报告 |

Verify 阶段的措辞是这套设计里最关键的一条：**"无法验证" ≠ "已反驳"**。若 Agent 或网络请求在完成验证前失败，报告会把论断列为"未验证"，而不是当作假的丢掉。

限制与成本：通过子 Agent 使用 Web 搜索和网页抓取，**需登录、私有、付费墙后的页面可能无有效内容**；会启动多个 Agent、**较快消耗 token**——建议从范围明确的问题开始，并限定时间、地区、受众或决策标准。用量观测见 [[cli-insights-usage]]。

### 保存与优先级

| 范围 | 位置 |
| --- | --- |
| 项目级 | `.qoder/workflows` |
| 用户级 | `~/.qoder/workflows` |
| Plugin | 插件提供 |
| 内置 | CLI 提供 |

> **名称冲突时项目级优先级高于插件级和内置。**

（注意这与 Subagent 的 Plugin > Project 方向相反，见 [[cli-subagent]]。）

### 脚本格式：`meta` 导出

保存的工作流是以 `meta` 导出对象开头的 JavaScript 文件：

```js
export const meta = {
  name: "repo-audit",
  description: "Audit a repository area and summarize risks",
  whenToUse: "Use when the user asks for a structured repository audit",
  phases: [
    { title: "Scan", detail: "Find relevant files and areas" },
    { title: "Analyze", detail: "Run focused analysis agents" },
    { title: "Summarize", detail: "Merge findings into a final report" }
  ]
};
```

`meta` 告诉 CLI 名称、说明、阶段，以及可选的使用场景（`whenToUse`）或输入 schema。

**通过 `args` 接收输入**：目标路径、issue ID、研究问题、选项——任何每次运行不同但不应改脚本的值。

### 可用辅助函数

脚本是普通 JavaScript，可用：**`agent()`、`parallel()`、`pipeline()`、`phase()`、`log()`、`workflow()`、`args`**。

### 执行流程六步

```text
1. CLI 选择已保存的工作流，或创建新的
2. 需要审查时展示名称、阶段、脚本和运行选项
3. 作为后台任务启动
4. 脚本启动子 Agent 并归入不同阶段
5. 中间结果保存在工作流运行时，不填满主会话上下文
6. 最终结果写入运行输出，回到当前会话总结
```

第 5 步是它相对"主会话直接干"的核心优势——与 Subagent 的上下文隔离同源。

**产物落盘位置**：脚本、manifest、journal、transcript 和输出写入 **`.qoder/sessions` 下的当前会话目录**。见 [[cli-session]]。

### 监控

| 入口 | 能看到 |
| --- | --- |
| `/workflows` | 工作流任务面板：运行中与已完成、状态、阶段、Agent、日志、**输出路径**、错误、最终结果 |
| `/tasks` | 与其他后台任务一起列出 |

运行时可在详情页查看单个 Agent；**若某 Agent 仍可控制，可跳过或重试它**。见 [[cli-task-tracker]]。

### 权限与安全边界

> **工作流脚本不能直接访问 shell、文件系统、网络、Node.js API 或 MCP 服务。所有副作用都通过子 Agent 发生。**

这意味着：加固工作流的正确位置**不是审计脚本，而是配置子 Agent 的权限**——用 [[cli-permission-model]] 控制能做什么，用 [[cli-hook-system]] 在工具调用前后执行组织级策略，用 [[cli-sandbox-network]] 兜底隔离。

成本上：验证大型或高成本工作流时先从小范围开始。

## 交叉引用

- [[cli-subagent]] — 工作流的执行单元；优先级方向与工作流相反
- [[cli-agent-team]] — 另一种多 Agent 协作形态的对比
- [[cli-task-tracker]] — `/tasks` 与 `/workflows` 面板、跳过/重试单个 Agent
- [[cli-permission-model]] — 约束工作流的正确位置
- [[cli-hook-system]] — 工具调用前后的组织级策略
- [[cli-sandbox-network]] — 子 Agent 副作用的隔离兜底
- [[cli-session]] — `.qoder/sessions` 下的运行产物
- [[cli-insights-usage]] — 多 Agent 工作流的 token 消耗观测
- [[cli-skill]] — 可复用流程说明与脚本化编排的分界
- [[cli-loop-system]] — 需要反复执行而非一次多阶段时的替代
- [[cli-plan-mode]] — 七种工作方式的整体选型
- [[cli-reference-index]] — `/workflows` 与 `deep-research` 速查

## 来源

- raw/qodercli/workflows.md [official-docs] 2026-08-15
- raw/qodercli/subagent.md [official-docs] 2026-08-15
