# JetBrains 插件 vs Qoder Desktop：能力差异矩阵

> 选型页：插件把 Qoder 的「编辑器内 AI 编码」完整搬进 JetBrains，但不带 Quest 自主委派、知识引擎与扩展体系；反过来，只有插件能把 IDE 里的数据库连接变成 AI 上下文。

## 概述

两者不是新旧关系，而是**同一 Agentic 能力栈的两种交付形态**：插件寄生在 JetBrains 宿主上，换取零迁移成本与宿主生态（数据库工具窗口、远程开发、既有工程配置）；Desktop 自带 IDE，因此能提供跨视图的 Quest 工作台、知识引擎与扩展市场这类需要控制整个 IDE 的能力。

一句话结论：**日常编码在插件里够用；长程自主任务、知识沉淀、团队扩展体系必须去 Desktop；数据库相关工作流只有插件能做。**

> 说明：下表中「Desktop 有 / 插件无」的判断依据是插件官方文档（8 篇）中未出现该能力，属于文档覆盖面推断，标 `[inferred]`；官方未明示「不支持」。

## 详细内容

### 一、两端对齐的能力

| 能力 | 插件 | Desktop | 备注 |
|---|---|---|---|
| NEXT 代码建议 | ✅ | ✅ | 均 `⌥ P` 唤出 / `Tab` 采纳；插件侧含 Ghost / Side-by-Side / Inline 三视图与 Tab to Jump（见 [[jb-next]]） |
| 行间会话 | ✅ | ✅ | 键位不同（见下文键位表） |
| 智能会话 Ask / Agent | ✅ | ✅ | 插件版 Agent 支持待办清单、跨文件编辑、终端、工具调用（见 [[jb-ai-chat]]） |
| 代码库索引 | ✅ | ✅ | 插件可查进度、配 ignore |
| 记忆（Memory） | ✅ | ✅ | 插件可查看 / 禁用自动记忆 / 清除；Desktop 的记忆并入 [[desktop-knowledge-engine]] |
| AI 规则（`.qoder/rules`） | ✅ | ✅ | 同源机制，见 [[desktop-rules]] |
| AGENTS.md | ✅ | ✅ | 插件侧即使声明「不扫描项目文件」也仍会加载 |
| MCP | ✅ | ✅ | 见 [[cli-tool-mcp]] |
| 内置工具 / 终端执行 | ✅ | ✅ | 插件在「插件设置 → 智能会话」控制自动运行 |
| 网络搜索 | ✅ | ✅ | — |
| 检查点回滚 | ✅ | ✅ | 插件：自动快照 + 回滚 Agent 改动 |
| 会话历史 | ✅ | ✅ | 命令、改动文件、回答全留痕 |
| 自定义斜杠指令 | ✅ | ✅ | 插件在「个人设置 → 指令」创建 |
| HTTP Proxy | ✅ | ✅ | 内网必配 |
| 账号 / Credits 体系 | ✅ | ✅ | 共用同一账号与额度，见 [[acct-credit]] |

### 二、Desktop 有、插件无 `[inferred]`

| 能力 | Desktop 侧位置 | 影响 |
|---|---|---|
| **Quest 自主委派工作台** | [[desktop-quest]]：三栏任务看板、多任务并行、平铺布局 | 插件无任务看板，长程任务无法批量托管 |
| **Experts 多智能体协同** | Quest 的 Experts 模式 | 插件只有单 Agent |
| **Spec / Goal 驱动开发** | Quest 的 spec-driven / goal-driven | 插件无规格化交付流 |
| **定时任务 / 执行环境选择** | Quest scheduled-tasks、execution-environments | 插件任务只能即时在本机跑 |
| **知识引擎（Repo Wiki + 知识卡片）** | [[desktop-knowledge-engine]] | 插件只有 Memory，缺代码侧自动沉淀 |
| **Hooks 生命周期钩子** | [[desktop-hook-system]] | 插件无法在 Agent 生命周期植入自动化 |
| **插件市场 / Skills / Subagent / Canvas** | Desktop extensions | 插件不可横向扩展能力 |
| **Plan 模式、Ultra Review、Browser / Computer Use Agent** | Desktop chat 扩展能力 | 插件无「先审方案再执行」与浏览器 / 桌面操作 |
| **模型分级选择、自定义模型** | model-tier-selector、custom-models | 插件未提供模型选择入口 |
| **移动端远程控制** | Desktop `设置 > 移动端` 开关（配合 [[mob-remote-control]]） | 插件任务不能用手机接管 |
| **Review & Commit / Git 集成视图** | Quest 右侧功能区 | 插件依赖 JetBrains 原生 Git |
| **语音输入 / Qoder Voice** | context/voice-input、qoder-voice | — |

### 三、插件有、Desktop 无

| 能力 | 说明 | 为何 Desktop 做不到 |
|---|---|---|
| **`@database` 数据库上下文** | 把 IDE 里配好的数据库连接转成 schema SQL 作为上下文，生成 SQL / 审 schema / 生成代码 | 依赖 JetBrains Database 工具窗口，Desktop 无该宿主组件 |
| **Query Console 内 NL2SQL** | Console 中 `Ctrl + Shift + I` 直接自然语言出 SQL，自动带当前库 schema | 同上 |
| **SQL 一键执行** | Ask 返回的 SQL 代码块带执行按钮，落到当前活跃 Console | 需宿主的连接会话 |
| **DataGrip 工作流** | 可在 DataGrip 工具栏固定 Qoder，纯数据库场景可用 | Desktop 非数据库工具 |
| **`db-metadata.json` 遗留库语义标注** | JSON 标注表 / 字段业务语义，AI 以标注为准 | 与数据库上下文链路绑定 |
| **复用宿主 IDE 生态** | 既有工程配置、运行调试配置、SSH / WSL / Dev Containers 远程开发 | Desktop 需重新配置工程 |

数据库能力细节见 [[jb-database]]。

### 四、键位差异（迁移必查）

| 操作 | 插件 | Desktop |
|---|---|---|
| 打开智能会话 | `⌘ ⇧ L` | `⌘ L` |
| 打开行间会话 | `⌘ ⇧ I` | `⌘ I` |
| 接受单条更改 | `⌘ Y` | `⌘ ⇧ ⏎` |
| 拒绝单条更改 | `⌘ N` | `⌘ ⇧ ⌫` |
| 接受 / 拒绝全部 | `⌘ ⏎` / `⌘ ⌫` | `⌘ ⏎` / `⌘ ⌫` |
| 打开设置 | `⌘ ,`（= IDE 设置，内含 Qoder 页） | `⌘ ,` 通用 / `⌘ ⇧ ,` Qoder IDE 设置 |
| 打开 Quest 面板 | 无 | `⌘ E` |

插件的 `⌘ ⇧ L` / `⌘ ⇧ I` 多一个 `⇧`，原因是 `⌘ L`（跳行）与 `⌘ I`（实现方法）在 JetBrains 中已被宿主占用 `[inferred]`。

### 五、选型建议

| 你的情况 | 建议 |
|---|---|
| 团队重度依赖 IDEA / PyCharm 工程配置，不想换 IDE | 插件（[[jb-quickstart]]） |
| 主要工作是 SQL / 数据库设计 / 遗留库改造 | 插件，或 DataGrip + 插件 |
| 通过 SSH / WSL / Dev Container 做远程开发 | 插件（完整支持宿主远程开发） |
| 需要长程自主任务、多智能体、Spec 驱动、定时任务 | Desktop 的 [[desktop-quest]] |
| 需要 Repo Wiki / 知识卡片沉淀项目知识 | Desktop（[[desktop-knowledge-engine]]） |
| 需要手机远程审批 / 接管任务 | Desktop 或 CLI（见 [[mob-remote-control]]） |
| 想在 CI / 脚本 / 无 GUI 环境跑 Agent | CLI（[[cli-quickstart]]、[[cli-session]]） |
| 想两者都用 | 可以：同账号共用 Credits，插件做日常编码，Desktop 跑长任务 `[inferred]` |

## 交叉引用

- [[jb-plugin]] — 插件实体页：安装、版本要求、设置分层
- [[jb-database]] — 插件独有数据库能力的完整机制
- [[jb-ai-chat]] — 插件会话能力的详细边界
- [[jb-next]] — 两端对齐的 NEXT 能力
- [[jb-quickstart]] — 插件侧上手路径
- [[desktop-editor]] — Desktop 的编辑器视图（对齐项的另一侧）
- [[desktop-quest]] — Desktop 独有的自主委派工作台
- [[desktop-knowledge-engine]] — Desktop 独有的知识沉淀体系
- [[desktop-hook-system]] — Desktop 独有的 Hooks
- [[mob-remote-control]] — 移动端可接管的是 Desktop / CLI，不含插件
- [[cli-session]] — 第三种形态：终端

## 来源

- raw/qoderplugin/*.md（8 篇全部）[official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/keyboard-shortcuts.md、quest/**、knowledge-engine/**、extensions/** [official-docs] 2026-08-15
- 「Desktop 有 / 插件无」清单与选型结论：基于两侧文档覆盖面对比推断 [inferred] 2026-08-15
