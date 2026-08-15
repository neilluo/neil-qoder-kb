# 内置 Agent 与 Skills

> Qoder CLI 内置的 Subagent 与 Bundled Skills 清单及用途

Qoder CLI 开箱内置了一组 Subagent 与 Skills，无需安装即可使用。本页列出它们的名称与用途。关于如何使用扩展能力，见 [内置能力总览](/zh/cli/built-ins)。

## 内置 Subagent

Subagent 是主 Agent 可派生的独立执行单元，用于隔离处理特定类型的任务。

| Agent              | 用途                                           | 约束                         |
| ------------------ | -------------------------------------------- | -------------------------- |
| `general-purpose`  | 通用 Agent，处理大多数用户请求与复杂多步任务。                   | 可用全部工具。                    |
| `Explore`          | 探索 Agent，只读地检索与理解代码；可指定彻底程度（快速 / 中等 / 非常彻底）。 | 只读，禁用写入与状态变更类工具；使用轻量模型。    |
| `Plan`             | 计划 Agent，设计实施方案，给出步骤、关键文件与架构取舍。              | 只读，禁用写入与状态变更类工具；继承当前会话模型。  |
| `statusline-setup` | 协助配置状态栏。                                     | 仅交互式界面可用（SDK 模式不注册）。       |
| `qoder-guide`      | 回答关于 Qoder CLI 功能与用法的问题。                     | 仅交互式界面可用（SDK 模式不注册）；只读工具集。 |

> 可通过 `agents.overrides` 配置项对特定 Agent 覆盖模型、工具或运行配置，也可禁用某个 Agent。自定义 Agent 见 [子代理](/zh/cli/builtins-reference)。

## 内置 Bundled Skills

Skills 是可复用的专业能力模板，通过 `/技能名` 或由 Agent 自动按需调用。

| Skill                 | 用途                                                                       |
| --------------------- | ------------------------------------------------------------------------ |
| `loop`                | 按固定间隔重复执行提示或斜杠命令。见 [Loop 命令参考](/zh/cli/loop-reference)。                  |
| `remember`            | 评审自动积累的记忆条目，提出晋升到说明文件的建议，并识别过期、冲突和重复的条目（需启用自动记忆）。                        |
| `run`                 | 启动并驱动项目的实际应用，以观察改动在运行时的效果。                                               |
| `run-skill-generator` | 创建或改进项目专属的 `run` 技能——即告知 Agent 如何构建、启动并驱动本项目应用；适用于配置项目、编写运行说明或验证构建/运行步骤。 |
| `batch`               | 在隔离的 git worktree 中生成并行工作代理，跨多文件应用批量改动（需当前目录为 git 仓库）。                   |
| `debug`               | 调试助手，辅助定位与修复问题。                                                          |
| `quest`               | 智能工作流编排器，通过专用子代理引导完成功能开发。                                                |
| `verify`              | 验证结果是否符合预期。                                                              |
| `security-scan`       | Qoder 云端安全扫描（支持 L2 轻量与 L3 深度评审）。                                         |
| `simplify`            | 简化代码或流程。                                                                 |
| `mcp-config`          | 管理 MCP 服务器配置。                                                            |

## 下一步

- 内置能力使用总览：[内置能力总览](/zh/cli/built-ins)。
- 自定义 Skills：[Skills](/zh/cli/builtins-reference)。
- 自定义 Agent：[子代理](/zh/cli/builtins-reference)。
