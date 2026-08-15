# Qoder Desktop 扩展体系指南

> Qoder IDE 通过 Skills、Subagent、Plugins、Canvas 四类扩展机制把专业知识、专用智能体、能力套件与可视化产物接入 Agent 工作流，Hooks 另见 [[desktop-hook-system]]。

## 概述

Desktop 的扩展体系分四层：**Skills** 打包可复用的专业流程、**Subagent（Custom Agent）** 提供独立上下文与工具白名单的专用智能体、**Plugins** 把 Skill/MCP/Agent/Command/Rule/Hook 组合成一次性安装的套件、**Canvas** 让 Agent 把结果渲染成可标注可分享的可视化面板。四者共享「用户级 `~/.qoder/` + 项目级 `.qoder/`，项目级优先」的配置模型，与 Qoder CLI 使用同一份磁盘布局。

## 详细内容

### 扩展类型速览

| 扩展 | 载体 | 用户级路径 | 项目级路径 | 触发方式 |
|------|------|-----------|-----------|----------|
| **Skill** | `SKILL.md` + 辅助文件 | `~/.qoder/skills/{skill-name}/SKILL.md` | `.qoder/skills/{skill-name}/SKILL.md` | 自动（按描述）或 `/skill-name` |
| **Subagent** | 单个 `.md`（frontmatter + 系统提示词） | `~/.qoder/agents/<agentName>.md` | `${project}/.qoder/agents/<agentName>.md` | 自动（按 `description`）或 `/agent-name` |
| **Plugin** | 组件套件（市场安装 / 本地导入） | User 级安装 | Project 级安装 | 自动、`/插件名`、市场 **Try now** |
| **Canvas** | `.canvas.tsx` | 项目内文件 | 项目内文件 | `/canvas` |
| **Hook** | shell 脚本 + `settings.json` | 见 [[desktop-hook-system]] | 见 [[desktop-hook-system]] | 生命周期事件 |

> 同名 Skill 时**项目级优先级更高**；手动放置 Skill 后需**重启 Qoder IDE**，再在输入框输入 `/` 查看已加载列表。

### Skills

Skills 把领域知识固化为可复用能力，模型根据用户请求与 Skill 描述**自主决定何时调用**。官方明确 **IDE 与 CLI 中 Skills 的使用方式完全一致**（参见 [[cli-skill]] 的 SKILL.md 编写规范与最佳实践）。

适用场景：需要领域知识的复杂工作流（代码审查、PDF 处理、API 设计）、标准化流程（提交规范、部署流程）、团队知识共享、高频重复且需专业指导的任务。

**内置 Skills**（IDE 会话或 Quest 中输入 `/` 可见）：

| 名称 | 用途 |
|------|------|
| `/create-skill` | 交互式引导创建新 Skill |
| `/create-skill-ui` | 为 Skill 生成交互式 HTML Widget |
| `/vercel-deploy` | 一键 Vercel 部署（OAuth + 构建 + 上线） |
| `/create-subagent` | 脚手架自定义子智能体 |
| `/canvas` | 在 Canvas 预览中创建或编辑 `.canvas.tsx` |

**Skill UI（Desktop 独有）**：Agent 可在执行过程中直接渲染可交互 HTML 组件（表单、图表、配置面板），组件内嵌在对话流中，无需跳转外部页面。首次使用需先让 Agent 为该 Skill 创建界面 —— 在 Quest 的 Agent 模式用 `/create-skill-ui`，实时预览迭代后保存为模板文件。

**Vercel Deploy**：Quest 下的一键部署工作流，覆盖 CLI 安装、OAuth 授权、项目构建到生产上线；首次部署会引导浏览器完成 Vercel 账号关联，成功后返回线上链接。前置条件：已有 Vercel 账号；项目是可构建的 Web 应用（Next.js / React / Vue / Svelte 等），缺少有效构建配置会失败。

**三种获取方式**：
1. `/create-skill <技能描述>` —— 内置助手交互式生成规范的 SKILL.md（不熟悉规范时首选）。
2. Skills CLI 安装第三方 Skill（在 Qoder IDE 终端内执行）：
   ```bash
   npx skills add vercel-labs/agent-browser -a qoder                                    # skills.sh 市场
   npx skills add https://github.com/anthropics/skills --skill skill-creator -a qoder   # GitHub 指定技能
   ```
3. 手动创建目录与 `SKILL.md`，放到上表路径后重启 IDE。

### Subagent（自定义智能体）

Custom Agent 拥有**独立的上下文窗口、工具权限和系统提示词**，当前通过 subagent 方式由主 Agent 调度。推荐用 `/create-agent <诉求>` 交互式创建（自动定义名称与描述、选工具权限、生成系统提示词模板、落到正确路径）。

frontmatter 字段：

| 字段 | 必填 | 说明 |
|------|------|------|
| `name` | 是 | 唯一标识名称 |
| `description` | 是 | 简短描述功能与专长，**用于模型自动选择** |
| `model` | 否 | 指定运行模型，不设置时跟随对话中的模型选择 |
| `tools` | 否 | 允许使用的工具列表，逗号分隔 |
| `skills` | 否 | 允许的技能列表 |
| `mcpServers` | 否 | 允许的 MCP 服务列表 |

```markdown
---
name: code-review
description: 代码审查专家，检查代码质量和安全性
tools: Read, Grep, Glob, Bash
model: "[ModelName](modelId)"
skills:
 - {skillName1}
mcpServers:
 - {mcpServerName1}
---

你是一位资深代码审查员，负责确保代码质量。
```

**支持的工具（8 个白名单）**：`Bash`（执行 shell 命令）、`Edit`（定向编辑文件）、`Write`（创建或覆盖文件）、`Glob`（检索文件）、`Grep`（检索文件内容）、`Read`（读取文件）、`WebFetch`（抓取 URL 内容）、`WebSearch`（带域过滤的 Web 搜索）。

模型切换入口：Quest 视图 **Setting → Agents** → 选中目标智能体 → **Change Model**，可为不同角色分配不同模型。

### Plugins（插件）

Plugin 是 Skill、MCP、Agent、Command、Rule、Hook 的**任意组合套件**，一次安装即引入一组协作能力：

| 组件 | 描述 |
|------|------|
| Skills | 面向复杂任务的特定智能体能力 |
| MCP Servers | 连接外部服务的 MCP 集成 |
| Agents | 可被主 Agent 调度的子代理 |
| Commands | 斜杠命令，用户手动触发的快捷操作 |
| Rules | 注入 AI 上下文的行为与风格约束 |
| Hooks | 在特定事件节点自动执行的脚本 |

**入口**：Quest 左侧导航底部「插件市场」，或 Qoder IDE 设置的「插件」面板右上角「插件市场」链接。市场分 7 类：Featured、Coding、DataBase、Workflow、DevOps、Product Design、Debug & Testing。插件卡片展示名称、简介、作者、下载量、安装状态；详情页可查看组件列表与插件信息（分类标签、开发者、最近更新时间、源代码地址）。

**安装与管理的关键约束**：
- 安装时选生效范围：**User 级**（所有会话）或 **Project 级**（指定项目）。安装后 Editor 与 Quest 均可用。
- 插件作为整体安装，**不支持仅安装其中部分组件**。
- **禁用插件后其包含的所有组件同时被禁用**，无需逐一操作。
- 来自插件的组件在各自设置面板中会标记来源插件，**不支持单独禁用、删除或修改**，必须通过所属插件操作。
- 创建：市场右上角 **+ 创建插件** → 跳转 Chat 区并自动选中内置 `plugin-creator` Skill 对话式创建；也可选择从本地文件夹导入。
- 管理入口三处：市场右上角「管理」、市场左侧分类底部「已安装」、Qoder IDE 设置「插件」面板（按用户级 / 项目级分 Tab，自定义区域底部有「导入」和「+ 新建」）。

### Canvas

Canvas 让 Agent 把文本、数据或分析结果渲染为带布局的面板（统计卡片、表格、图表），产物是标准的 **`.canvas.tsx` 文件**，改动即时反映在 Canvas 预览面板；**对话即修改** —— 不需手写源码，提出调整要求即可让 Agent 更新源码并重新渲染。

- **适用场景**：数据看板（日志/指标分析后生成统计值与趋势图）、结构化报告（性能剖析、依赖分析分块呈现）、架构与流程可视化（状态流转、模块依赖）。
- **标注**：进入标注模式 → 点选具体元素或自由圈出区域 → 输入修改建议 → 标注作为上下文附加到对话，Agent 据此更新源码并重渲染。比文字描述"第三张图的图例位置"更快、歧义更少。
- **分享**：顶部工具栏「发布」→ 确认后发布到企业内，**仅在所属企业组织内可见**，不对外公开。按钮变为「已发布」，下拉菜单提供**同步**（把最新内容同步到已发布版本，更新「上次同步时间」）、**取消发布**（原链接失效）、**拷贝链接**。已发布内容在企业管理后台左侧导航「我的分享」查看（未发布过任何内容时该入口不显示）。⚠️ **分享能力仅对 Teams / Enterprise 计划账号生效**。
- **封装为 Skill**：高频生成相似结构的 Canvas 时，把工作流封装成 Skill，包含触发描述、布局规格（分区结构/卡片类型/图表样式）、数据来源（数据库查询/接口请求/日志分析脚本）、格式约定（数值精度/时间格式/颜色编码），团队任何人一句提示词即可复现一致结构。

### Desktop 与 CLI 的差异边界

| 能力 | Desktop（IDE / JetBrains 插件） | Qoder CLI |
|------|-------------------------------|-----------|
| Skills | 使用方式**完全一致**；额外提供 Skill UI（对话内 HTML Widget）、`/create-skill-ui`、`/vercel-deploy`、`/canvas` 等 IDE/Quest 场景内置 Skill；手动新增需重启 IDE | 见 [[cli-skill]]，同一份 `~/.qoder/skills/` 与 `.qoder/skills/` 磁盘布局 |
| Subagent | 8 工具白名单；frontmatter 支持 `skills` / `mcpServers`；Quest 提供 Setting → Agents → Change Model 图形化换模型 | 见 [[cli-subagent]]，官方以 CLI 文档为完整参考 |
| Plugins | 图形化插件市场（7 分类、搜索、Try now、User/Project 双 Tab 管理） | 见 [[cli-plugin]] |
| Canvas | 内置 Canvas 预览面板 + 画布标注 + 企业内发布分享（Teams/Enterprise） | 见 [[cli-canvas-system]] |
| Hooks | 12 个事件、仅 `command` / `http` 两种 handler、不支持热加载 | 见 [[cli-hook-system]]，事件与 handler 类型更多 |

> 官方对 Skills 与 Subagent 的完整规范都指向 CLI 文档，说明两者在引擎层是同一套实现，Desktop 侧差异集中在**图形入口与 IDE/Quest 专属能力**上。[inferred]

## 交叉引用

- [[desktop-hook-system]] — Hooks 是扩展体系的第五类，事件、配置与工具名映射独立成页
- [[desktop-mcp]] — Plugin 中的 MCP Servers 组件对应的传输类型与配置格式
- [[desktop-experts]] — 自定义专家团可为每个专家挂载 Skills 与 MCP
- [[desktop-quest]] — 插件市场、Setting → Agents 等扩展管理入口所在视图
- [[cli-skill]] — Skills 完整规范（SKILL.md 编写、最佳实践、排障）
- [[cli-subagent]] — Subagent 完整指南（自动创建、CLI 中的用法）
- [[cli-plugin]] — CLI 侧插件机制
- [[cli-canvas-system]] — CLI 侧 Canvas 能力

## 来源

- raw/qoderdesktop/extensions/skills.md [official-docs] 2026-08-15
- raw/qoderdesktop/extensions/subagent.md [official-docs] 2026-08-15
- raw/qoderdesktop/extensions/plugins.md [official-docs] 2026-08-15
- raw/qoderdesktop/extensions/canvas.md [official-docs] 2026-08-15
