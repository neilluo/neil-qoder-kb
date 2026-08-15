# CLI Memory System — 记忆系统

> 静态记忆（`AGENTS.md` + `.qoder/rules/`）与自动记忆双轨；核心是 **Rules 的四种生效方式**决定内容何时进上下文，以及**记忆是建议、不是强制策略**。

## 概述

| 机制 | 谁来写 | 适合内容 | 作用域 | 查看入口 |
| --- | --- | --- | --- | --- |
| **静态记忆** | 用户或团队 | 明确、稳定、希望每次会话都遵守的说明。`AGENTS.md` 放整体说明，rules 按主题或文件范围拆分 | 用户级、项目级、本地项目级、插件提供 | `/memory` |
| **自动记忆** | Qoder CLI | 从对话中学到的可复用信息：偏好、反馈、项目背景、外部资料位置 | 项目级；可选用户级 | `/memory` 打开 auto-memory folder；`/memory manage` 管理主题文件 |

一条贯穿性原则：**必须强制执行的安全策略不要写记忆**，放权限配置或 Hooks，见 [[cli-permission-model]] 与 [[cli-hook-system]]。

## 详细内容

### 静态记忆文件的四个位置

```text
~/.qoder/AGENTS.md
<project>/AGENTS.md
<project>/AGENTS.local.md
<project>/.qoder/rules/**/*.md
```

| 位置 | 用途 | 适合提交 |
| --- | --- | --- |
| `~/.qoder/AGENTS.md` | 跨项目通用偏好和工作习惯 | 否 |
| `<project>/AGENTS.md` | 团队共享的项目规则、架构说明、常用命令 | **是** |
| `<project>/AGENTS.local.md` | 本机上的项目私有说明（本地服务地址、个人测试数据） | 否 |
| `<project>/.qoder/rules/**/*.md` | 按主题或文件范围拆分的项目规则 | **是** |

文件名可通过 **`context.fileName`** 改成单个文件名或文件名数组，默认 `AGENTS.md`。见 [[cli-config-scope]]。

### 加载逻辑：向上查找 + 按需补充

- **用户级**：加载用户配置目录的 `AGENTS.md`
- **项目 / 本地项目**：在**可信工作区内**，从当前工作区目录向父目录查找 `AGENTS.md`、`AGENTS.local.md`、`.qoder/rules/**/*.md`，**默认到 `.git` 所在目录为止**
- **子目录记忆启动时不预加载**：只有成功读取子目录里的文件后，才从该文件所在目录向上补充此前未加载的记忆；这些内容会进入后续上下文并显示在 `/memory` 中

在 `/repo/packages/app` 启动时检查：

```text
/repo/packages/app/AGENTS.md
/repo/packages/app/.qoder/rules/*.md
/repo/packages/AGENTS.md
/repo/packages/.qoder/rules/*.md
/repo/AGENTS.md
/repo/.qoder/rules/*.md
```

从 `/repo` 启动则**不会**预加载 `/repo/packages/app/` 下的记忆。这直接支撑了官方那条最佳实践——**在要处理的子目录启动**，见 [[cli-best-practices]]。边界由 `context.memoryBoundaryMarkers`（默认 `['.git']`）控制。

### Rules：四种生效方式

规则是 `.qoder/rules/` 下按主题拆分的 Markdown，用来替代臃肿的单个 `AGENTS.md`。**未配置加载相关 frontmatter 时默认始终生效；`trigger` 存在时优先于 `alwaysApply`。**

| 生效方式 | 配置 | 加载行为 |
| --- | --- | --- |
| **始终生效** | 不写 frontmatter，或 `trigger: always_on`，或 `alwaysApply: true` | 启动/刷新记忆时加载**规则正文** |
| **手动引入** | `trigger: manual` 或 `alwaysApply: false` | **不自动注入正文** |
| **模型决策** | `trigger: model_decision` + **非空 `description`** | 只注入**规则路径和说明**，模型判断相关时再读正文 |
| **指定文件生效** | `trigger: glob` + `glob`，或直接配 `paths` | 访问匹配文件后**按需加载**正文 |

> **缺少必需字段时规则正文不会自动注入上下文**——`model_decision` 少了 `description`、`glob` 少了 `glob`，规则就静默失效。这是"规则写了没用"的头号原因。

### Rules frontmatter 五字段

| 配置项 | 可用值 | 说明 |
| --- | --- | --- |
| `trigger` | `always_on` / `manual` / `model_decision` / `glob` | 生效方式 |
| `alwaysApply` | `true` / `false` | **兼容配置**：`true` ≡ `always_on`，`false` ≡ `manual` |
| `description` | 字符串 | 模型决策规则的说明，帮模型判断是否读正文 |
| `glob` | 单个 glob 或列表 | 与 `trigger: glob` 搭配 |
| `paths` | 单个 glob 或列表 | **行为等价于 `trigger: glob` + `glob`** |

`glob` / `paths` 的两个关键性质：

- **项目级规则的 glob 相对包含 `.qoder/` 的项目目录匹配；用户级规则的 glob 相对当前项目根目录匹配**
- 两者都是**内部路由元数据，只决定何时生效，不会随正文注入模型上下文**

gitignore 风格匹配示例：

| 模式 | 匹配 |
| --- | --- |
| `**/*.ts` | 任意目录下所有 TS 文件 |
| `src/**/*` | `src/` 下任意深度 |
| `*.md` | 任意目录的 Markdown |
| `/*.md` | **仅项目根目录**的 Markdown |
| `src/components/*.tsx` | 直接位于该目录（**不含嵌套**） |

```markdown
---
trigger: glob
glob:
  - src/api/**
  - "**/*.test.ts"
---

# API 规则
- 使用 `src/api/schema/` 下的共享 schema 校验请求体。
```

### 会话中热更新

> 规则加载后，Qoder CLI 会在**本次会话剩余时间里持续监视该文件**，编辑会在下一轮被感知，**无需重启**。

按路径生效的规则在首次匹配到被访问文件时也会被纳入监视。这让"边调规则边验证"成为可行工作流。

### `AGENTS.md` 写什么、不写什么

适合写：

- 构建、测试、格式化、发布命令
- 项目目录结构与关键模块边界
- 代码风格、命名规则、评审要求
- 团队约定的工作流（提交、分支、测试数据准备）
- 对当前仓库长期有效的安全或合规注意事项

不适合写：

- 只对当前这次任务有用的临时状态
- 会很快过期的排期和进度
- 从代码或 README 就能直接看出的长篇重复内容
- **必须强制执行的安全策略**——放权限配置或 Hooks

判断标准一句话：**"下次会话还要知道的事实和约定"**。指令越具体越稳定。

### `@` 导入

`@path/to/file` 引入其他文件，**相对路径基于当前 `AGENTS.md` 所在目录解析**。

| 规则 | 说明 |
| --- | --- |
| 支持路径形式 | 相对路径、绝对路径、`~/` |
| 不被识别为导入 | Markdown **行内代码和代码块**中的 `@...` |
| 项目边界 | 项目和本地项目记忆**默认只允许导入项目边界内的文件**；指向项目外需显式批准或安全设置允许 |
| 递归 | 会递归展开，**有深度限制**防止循环导入 |
| 例外 | npm 包名、普通提及、无文件特征的 `@word` 不按文件导入处理 |

想在文本中纯提及就写成 `` `@README.md` ``。

### 自动记忆：四类内容

| 类型 | 用途 |
| --- | --- |
| `user` | 用户角色、长期偏好、跨项目工作习惯 |
| `feedback` | 对工作方式的纠正或确认，例如"以后不要这样做" |
| `project` | 当前项目中**无法直接从代码推导**的背景、约束或决策原因 |
| `reference` | 外部系统、看板、仪表盘、文档等资料位置 |

自动记忆是**本机文件，不会随提交代码同步到其他机器**，也可能过期。

### 启用自动记忆

> **只在交互式会话中运行；修改后需重启 Qoder CLI。**

| 方式 | 写法 |
| --- | --- |
| TUI | `/settings` → 搜索 **Auto Memory** → 打开开关 |
| 配置文件 | `{"autoMemoryEnabled": true}`（顶层键） |
| 环境变量 | `QODER_MEMORY=1 qoder` |
| 加用户级根目录 | `QODER_MEMORY=1 QODER_MEMORY_USER=1 qoder` |

两个优先级事实：**显式设置的 `QODER_MEMORY` 优先于 `settings.json`**；**`QODER_MEMORY_USER` 只有在自动记忆已启用时才生效**。

未启用时 `/memory` 仍可管理 `AGENTS.md`，但 `/memory manage` 会提示自动记忆不可用。

### 自动记忆存储结构

```text
~/.qoder/projects/<project>/memory/     # 项目级
~/.qoder/memory/                        # 用户级（需 QODER_MEMORY_USER）

memory/
├── MEMORY.md                 # 索引
├── user-preferences.md
├── feedback-testing.md
└── project-release-context.md
```

> **`MEMORY.md` 是索引，不应写长篇正文。启动时最多读取前 200 行或约 25KB。**

超出部分会被截断——详细内容必须放主题文件、由索引指向。

### 管理入口

| 入口 | 功能 |
| --- | --- |
| `/memory` | 记忆概览：用户级 / 项目级 / 本地项目级文件；启用自动记忆时显示 `Open auto-memory folder`（用系统文件管理器打开） |
| `/memory manage` | 自动记忆管理器：查看、打开、编辑、删除主题文件。**删除主题文件会同步移除 `MEMORY.md` 索引行** |
| `/init` | 生成项目 `AGENTS.md` |
| 自然语言 | "记住这个项目的集成测试需要先启动本地 Redis。" / "忘记之前关于旧部署脚本的记忆。" |

内容更像团队规则时应明确要求："把这条测试约定加到项目 `AGENTS.md`。"

### 排查

| 症状 | 检查 |
| --- | --- |
| **不遵守 `AGENTS.md`** | `/memory` 确认文件在列表中 → 当前目录是否可信工作区（**未信任不加载项目设置、Hooks、MCP 和 `AGENTS.md`**）→ 用户/项目/本地三层是否有冲突指令 → **`agentsMdExcludes` 是否排除了它** → 把笼统要求改成可验证规则 |
| **`@` 导入无效** | 路径真实存在？是否写在代码块/行内代码里？项目外导入默认被阻止 |
| **自动记忆没出现** | 是 TUI 交互式会话吗 → 启动时设了 `QODER_MEMORY=1` 吗 → `/memory` 有 auto-memory folder 入口吗 → **不是每轮都保存，0 条是正常结果** |
| **记忆过期** | 记忆反映写入时的上下文；处理当前代码/配置/外部状态时**以当前文件和系统为准**，发现过期就更新或删除 |

更多症状见 [[cli-troubleshooting]]。

## 交叉引用

- [[cli-knowledge-repo-wiki]] — 三层知识（说明规则 / 长期记忆 / 结构化知识模块）的加载时机差异
- [[cli-config-scope]] — `context.fileName`、`memoryBoundaryMarkers`、`agentsMdExcludes`、文件夹信任
- [[cli-best-practices]] — "从子目录启动"与分层项目说明的依据
- [[cli-permission-model]] — 强制策略应放权限而非记忆
- [[cli-hook-system]] — 需要不可绕过的约束时用 Hooks
- [[cli-subagent]] — Subagent 的 `memory` 作用域字段依赖自动记忆能力
- [[cli-plan-mode]] — Plan 阶段产出的方案与长期记忆的分工
- [[cli-session]] — 会话启动时的记忆加载时机
- [[cli-glossary]] — Memory File 官方定义含 `AGENTS.local.md`
- [[cli-reference-index]] — `/memory` 与 `context.*` 配置速查
- [[cli-troubleshooting]] — 记忆/加载类问题统一入口
- [[waker-memory]] — QoderWake 的记忆系统对比

## 来源

- raw/qodercli/memory.md [official-docs] 2026-08-15
- raw/qodercli/how-memory-works.md [official-docs] 2026-08-15
- raw/qodercli/settings-reference.md [official-docs] 2026-08-15
