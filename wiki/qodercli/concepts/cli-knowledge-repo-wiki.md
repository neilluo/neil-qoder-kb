# CLI Knowledge Base & Repo Wiki — 知识沉淀与仓库 Wiki 生成

> 知识库是 Qoder CLI 可跨会话复用的项目/团队长期知识（分三层：项目说明与规则、长期记忆、结构化知识模块）；`qoder wiki` 则把一个代码仓库自动分析成结构化 Wiki 文档。

## 概述

两件相关但不同的事：

- **知识库（Knowledge Base）**——喂给 Agent 的输入。让它不必每次从零理解项目。
- **Repo Wiki（`qoder wiki`）**——由 Agent 产出的文档。把仓库逆向成人和 Agent 都能读的结构化 Wiki。

前者是"怎么让 Agent 懂你的项目"，后者是"怎么把项目讲清楚"。产出的 Repo Wiki 提交回仓库后，又会成为知识库的第三层，形成闭环。

## 详细内容

### 知识的三个层次

| 层次 | 载体 | 加载方式 | 适合放什么 |
| --- | --- | --- | --- |
| **项目说明与规则** | `AGENTS.md` + 规则文件 | 会话开始**自动加载** | 所有贡献者都应遵守的约定：包管理器、命名、测试命令、代码风格 |
| **长期记忆** | 个人级 / 项目级记忆 | 相关记忆自动加载 | 沉淀下来的偏好、事实、习惯 |
| **结构化知识模块** | 项目内的模块说明文档 | **按需检索**，不全量入上下文 | 子系统架构、关键文件、职责边界——"花大精力弄清且会反复用到"的知识 |

三层的关键差异在**加载时机**：前两层每次会话都进上下文（所以必须精简），第三层只在相关任务时被检索（所以可以详细）。

**这直接决定了内容该放哪一层**：`AGENTS.md` 写纲要与索引，详细内容拆到结构化知识模块。把长文档塞进 `AGENTS.md` 会持续消耗每一次会话的上下文。

记忆的完整层级与路由规则见 [[cli-memory-system]]，上下文协同机制见 [[cli-memory-system]] 中的上下文小节。

### 接入路径

```
/init                      # 分析项目，生成初始 AGENTS.md（最简单的起点）
  ↓
手写项目约定进 AGENTS.md
  ↓
日常使用中让 Qoder 记住反复出现的偏好
  ↓
/remember                  # 定期评审自动记忆
```

`/remember` 做三件事：

1. 提出把自动记忆**晋升**到项目说明 / 本地说明文件的建议
2. 识别**过期**条目
3. 识别**冲突与重复**条目

内置的记忆管理 Subagent 负责添加、去重、组织记忆条目并路由到合适的存储位置，见 [[cli-subagent]]。

### Agent 如何使用知识库

| 阶段 | 行为 |
| --- | --- |
| **自动加载** | 会话开始时加载项目说明、规则、相关长期记忆 |
| **按需检索** | 面对具体任务时检索相关知识模块，**不一次性全量加载**（省上下文） |
| **作为约束** | 检索到的约定影响规划与代码生成，使产出符合团队实践 |
| **持续更新** | 任务完成后如发现知识与代码现状不一致，据此更新知识内容 |

### 知识库最佳实践

- **只写会被复用的知识**——一次性临时信息不属于知识库
- **保持精简与准确**——`AGENTS.md` 每次会话都加载
- **明确层次**——共享约定进项目说明；个人偏好进本地/个人级记忆；子系统深度知识进结构化知识模块
- **定期维护**——代码演进后及时 `/remember` 整理，避免过期知识误导 Agent
- **避免冲突与重复**——同一条约定不要在多层重复；冲突时保留最新最准确的一份

更多官方实践见 [[cli-best-practices]]。

### Repo Wiki：`qoder wiki`

```bash
qoder wiki                      # 在目标仓库根目录运行
```

**前提条件**：

1. 已完成登录认证（`qoder` 登录，或设置 `QODER_PERSONAL_ACCESS_TOKEN`），见 [[cli-authentication]]
2. 设备可访问 Qoder 服务——**首次运行需准备 Wiki 组件，生成时也需要网络**

组件由 Qoder CLI 自动准备与自动更新（每次运行检查官方支持版本），**无需单独安装或手动升级**。

### `qoder wiki` 选项

| 选项 | 说明 |
| --- | --- |
| `--repo <path>` | 目标仓库路径。**可多次指定**以处理多个仓库 |
| `--language <languages>` | 逗号分隔的输出语言，如 `zh,en` |
| `--branch <branch>` | 要处理的 Git 分支。省略时用当前 `HEAD` |
| `--regenerate` | 从头重新生成，**并删除已有的可复用 Wiki 数据** |
| `--help` | 查看当前 Wiki 组件支持的完整选项 |

`wiki` **之后**的选项传给 Wiki 组件，因此选项集合随组件版本变化——不确定时跑 `qoder wiki --help`。

### 工作目录：位置决定语义

```bash
qoder --cwd /path/to/repo wiki        # --cwd 在 wiki 之前 → CLI 层工作区
qoder --workspace /path/to/repo wiki
qoder wiki --repo /path/to/repo       # --repo 在 wiki 之后 → 组件层目标仓库
```

**`--cwd` / `--workspace` 必须放在 `wiki` 之前**，放到后面会被当成组件参数。这是最容易踩的一个坑。

### 网络与代理

运行 RepoWiki 时 Qoder CLI 会**向组件传递**这些变量：`HTTP_PROXY`、`HTTPS_PROXY`、`ALL_PROXY`、`NO_PROXY`、`NODE_EXTRA_CA_CERTS`。

受限网络下的组件准备失败、自动更新失败、认证失败、Wiki 生成失败，基本都是代理或证书问题，见 [[cli-sandbox-network]]。

**版本检查暂时不可用时**，若本地已有可用版本，Qoder CLI 会继续使用它而非直接失败——这是刻意的降级设计。

### 常见问题

| 症状 | 处理 |
| --- | --- |
| 找不到 `qoder wiki` 命令 | 升级到最新版 → 确认网络 → 重跑 `qoder --help` |
| 认证失败 | 确认已登录或 `QODER_PERSONAL_ACCESS_TOKEN` 正确 |
| 组件准备 / 自动更新失败 | 检查网络、代理、证书后重跑 |
| 想更新 Wiki 组件 | 直接跑 `qoder wiki`，自动检查并应用官方支持版本 |
| 想完全重新生成 | `qoder wiki --regenerate`（会先删除已有可复用数据） |

## 交叉引用

- [[cli-memory-system]] — 三层知识中的项目说明与长期记忆的完整机制、`/remember` 与 `AGENTS.md` 加载规则
- [[cli-subagent]] — 内置记忆管理 Subagent 如何路由记忆条目
- [[cli-authentication]] — `qoder wiki` 的登录前提与 `QODER_PERSONAL_ACCESS_TOKEN`
- [[cli-sandbox-network]] — RepoWiki 传递的代理与证书变量
- [[cli-best-practices]] — 知识沉淀的官方实践建议
- [[cli-skill]] — 用 Skills 复用团队工作流，与知识库互补
- [[cli-reference-index]] — `qoder wiki` 在全部子命令中的位置
- [[cli-troubleshooting]] — 组件准备与网络失败的排查步骤

## 来源

- raw/qodercli/knowledge-base.md [official-docs] 2026-08-15
- raw/qodercli/repo-wiki.md [official-docs] 2026-08-15
- raw/qodercli/how-memory-works.md [official-docs] 2026-08-15
