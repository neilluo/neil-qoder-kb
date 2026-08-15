# Qoder JetBrains 插件

> Qoder 在 JetBrains 全系 IDE 中的插件形态：把 Agentic 编码（补全 / 会话 / 智能体）装进 IntelliJ IDEA、PyCharm、GoLand、DataGrip 等既有 IDE，不需要迁移到 Qoder Desktop。

## 概述

Qoder 插件是 Qoder 产品家族的「寄生式」交付形态——它不自带 IDE，而是复用 JetBrains IDE 的编辑器、终端、数据库工具窗口等宿主能力，在其上叠加 AI 能力面板。核心价值是**零迁移成本**：团队已有的 JetBrains 工程配置、运行调试配置、数据库连接全部保留，只增加一个插件。

对于「IDEA 里能不能用 Qoder」这类问题，答案是：可以，且账号 / Credits 与 Qoder 主站体系共用；但能力集是 Desktop 的子集（见 [[jb-vs-desktop]]），同时多出数据库上下文这一独有能力（见 [[jb-database]]）。

## 详细内容

### 安装与版本要求

| 项 | 要求 |
|---|---|
| 宿主 IDE 版本 | JetBrains IDE **2020.3 或更高** |
| 操作系统 | macOS / Windows / Linux |
| 支持的 IDE | IntelliJ IDEA、Android Studio、PyCharm、GoLand、CLion 等全系 JetBrains IDE；DataGrip 亦可用（见 [[jb-database]]） |
| 远程开发 | 完整支持 JetBrains 远程开发工作流：**SSH、WSL、Dev Containers** |
| 账号 | 注册即得 300 Credits，超出后按套餐购买（见 [[acct-credit]]） |

两种安装路径：

1. **插件市场**（推荐）：`Settings`（macOS `⌘ ,` / Win-Linux `Ctrl Alt S`）→ 搜索 `Qoder` → Install。
2. **磁盘手动安装**（市场不可达时）：下载 `qoder-jetbrains-latest.zip`（`download.qoder.com/qoderjb/`）→ `Settings > Plugins` → 齿轮图标 → `Install Plugin from Disk` → 选 zip。

两种方式安装后都需**重启 IDE**。完整上手流程见 [[jb-quickstart]]。

### 三个能力入口

插件把所有能力收敛到三个入口，其余都是这三者的衍生：

| 入口 | 快捷键（macOS / Win-Linux） | 定位 |
|---|---|---|
| **智能会话面板** | `⌘ ⇧ L` / `Ctrl Shift L` | 右侧面板，Ask（问答）与 Agent（智能体）两种模式，见 [[jb-ai-chat]] |
| **行间会话** | `⌘ ⇧ I` / `Ctrl Shift I` | 编辑器内定点改写 / 生成，见 [[jb-ai-chat]] |
| **NEXT 代码建议** | `⌥ P` / `Alt P` 手动触发，`Tab` 采纳 | 代码库感知的预测式补全，见 [[jb-next]] |

> ⚠️ 快捷键与 Qoder Desktop **不同**：Desktop 用 `⌘ L` / `⌘ I`，插件统一多一个 `⇧`（因为 `⌘ I`/`⌘ L` 在 JetBrains 中已被宿主占用）。从 Desktop 切过来的用户最容易踩这个坑。

### 设置的两层结构

插件的配置被切成两层，找不到某个开关时先判断它属于哪一层：

| 层 | 入口 | 管什么 |
|---|---|---|
| **个人设置** | 智能会话面板右上角下拉 → 个人设置 | MCP 服务、记忆（Memory）、AI 规则、代码库索引、自定义指令（斜杠指令） |
| **插件设置** | 同一下拉 → 插件设置；或 IDE `Settings > Qoder` | 代码补全开关与补全长度、NES 展示与执行方式、智能会话（工具使用 / 自动运行）、HTTP Proxy、自动更新、AI 回复语言 / 界面语言 / 本地存储路径 |

记忆点：**「AI 怎么懂我的项目」属于个人设置，「插件怎么运行」属于插件设置**。

### 项目级定制

- **AI 规则**：`.qoder/rules` 目录下的配置文件声明项目专有约定（框架、代码风格、架构模式），机制与 [[desktop-rules]] 同源。
- **AGENTS.md**：项目根目录的 AGENTS.md 会被始终纳入上下文（即使显式要求不扫描项目文件），适合放表命名规范、SQL Guideline、数据库方言声明。
- **MCP**：连接内部文档、私有 API、数据库 schema 等外部数据源，概念同 [[cli-tool-mcp]]。
- **代码库索引**：可在个人设置中查看实时索引进度、配置 ignore 目录以优化性能。

### 能力边界

插件覆盖「编辑器内的 AI 编码」，**不包含** Desktop 的 Quest 自主委派工作台、Repo Wiki / 知识卡片体系、Hooks、插件市场等（详见 [[jb-vs-desktop]]）。需要长程自主任务时，路径是 Desktop 的 [[desktop-quest]] 或 [[cli-session]]。

## 交叉引用

- [[jb-quickstart]] — 安装、登录到首次使用的完整步骤与快捷键总表
- [[jb-ai-chat]] — 智能会话与行间会话的能力与用法
- [[jb-next]] — NEXT 预测式代码建议机制
- [[jb-database]] — 插件独有的数据库上下文能力
- [[jb-vs-desktop]] — 与 Qoder Desktop 的能力差异矩阵（选型用）
- [[desktop-editor]] — Desktop 的对应形态（同样是 NEXT + 行间会话 + 会话面板三入口）
- [[product-family-overview]] — Qoder 产品家族全景中插件的位置
- [[cli-tool-mcp]] — MCP 机制的通用说明

## 来源

- raw/qoderplugin/introduction.md [official-docs] 2026-08-15
- raw/qoderplugin/quick-start.md [official-docs] 2026-08-15
- raw/qoderplugin/settings.md [official-docs] 2026-08-15
- raw/qoderplugin/keyboard-shortcuts.md [official-docs] 2026-08-15
- 与 Desktop 快捷键 / 能力边界的对比结论：raw/qoderdesktop/user-guide/keyboard-shortcuts.md 对照 [inferred] 2026-08-15
