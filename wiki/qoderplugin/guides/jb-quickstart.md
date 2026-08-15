# JetBrains 插件上手指南

> 从零到能用：环境确认 → 安装（市场 / 磁盘）→ 登录 → 三个入口各跑一遍 → 按需调设置。附完整快捷键总表与常见卡点。

## 概述

插件上手的实际耗时集中在两处：一是插件市场不可达时改走磁盘安装，二是快捷键与 Qoder Desktop 不同导致「按了没反应」。按本页顺序走一遍，约 5 分钟可完成首个 AI 生成的单测并运行。

## 详细内容

### 步骤 1：环境确认

- 操作系统：macOS / Windows / Linux
- JetBrains IDE：**2020.3 或更高**（IntelliJ IDEA、Android Studio、PyCharm、GoLand、CLion 等均可）
- 远程开发（SSH / WSL / Dev Containers）下同样完整可用

### 步骤 2：安装插件

**方法一：插件市场**

1. 打开 `Settings`：macOS `⌘ ,`，Windows/Linux `Ctrl Alt S`
2. 搜索框输入 `Qoder`，回车
3. 点 **安装**

**方法二：磁盘手动安装**（市场安装失败时）

1. 下载 `qoder-jetbrains-latest.zip`（`download.qoder.com/qoderjb/`）
2. `Settings` → **Plugins**
3. 点齿轮 / 设置图标 → **Install Plugin from Disk**
4. 选中下载的 `.zip`

> 两种方式安装完成后**都要重启 IDE**，否则侧边栏不会出现 Qoder 图标。

### 步骤 3：登录

1. 点右侧导航栏的 **Qoder 图标**
2. 在弹出的智能会话面板中点 **登录**

未注册的话，注册即获 300 Credits（额度机制见 [[acct-credit]]）。

### 步骤 4：打开项目

打开本地项目，或从 GitHub 克隆一个示例项目。打开后建议先等**代码库索引**跑完（进度在「个人设置 → 代码库索引」），索引未完成时跨文件相关的建议质量会下降。

### 步骤 5：三个入口各跑一遍

**① 触发 NEXT 代码建议**

1. 输入一段代码片段，或直接用注释写自然语言需求（如 `Initialize a list.`）
2. 按 `⌥ P`（macOS）/ `Alt P`（Win-Linux）
3. `Tab` 接受

支持多行编辑与实时补全，机制详见 [[jb-next]]。

**② 发起行间会话**

1. 编辑器中按 `⌘ ⇧ I` / `Ctrl Shift I`
2. 输入诉求并回车（如「添加处理文件更新的方法」）
3. 需要采纳生成结果时按 `⌘ ⏎` / `Ctrl Enter`

**③ 开始智能会话**

1. 点 Qoder 图标或按 `⌘ ⇧ L` / `Ctrl Shift L`
2. 在右侧面板输入需求（如「为所选的方法生成单测并运行」）
3. 回车，Agent 生成测试文件后按提示点 **运行**

Ask / Agent 的选择依据见 [[jb-ai-chat]]。

### 步骤 6：按需调设置

| 想做的事 | 去哪 |
|---|---|
| 装 MCP、管记忆、写 AI 规则、看索引进度、建斜杠指令 | 会话面板右上角下拉 → **个人设置** |
| 开关补全 / 调补全长度、NES 展示方式、工具与自动运行、HTTP Proxy、自动更新、AI 回复语言 | 同一下拉 → **插件设置**；或 IDE `Settings > Qoder` |

内网环境优先配 **HTTP Proxy**（插件设置内），否则登录与补全都会失败。

### 快捷键总表

**通用**

| 操作 | macOS | Windows/Linux |
|---|---|---|
| 打开 / 关闭智能会话 | `⌘ ⇧ L` | `Ctrl Shift L` |
| 打开插件设置 | `⌘ ,` | `Ctrl Alt S` |

**智能会话**

| 操作 | macOS | Windows/Linux |
|---|---|---|
| 发送消息 | `⏎` | `⏎` |
| 输入框换行 | `⇧ ⏎` | `Shift ⏎` |
| 添加上下文 | `@` | `@` |
| 将所选内容添加到聊天 | `⌘ ⌥ I` | `Ctrl Alt I` |
| 接受全部建议更改 | `⌘ ⏎` | `Ctrl ⏎` |
| 拒绝全部建议更改 | `⌘ ⌫` | `Ctrl Backspace` |

**代码补全 / NEXT**

| 操作 | macOS | Windows/Linux |
|---|---|---|
| 接受内联建议 | `Tab` | `Tab` |
| 放弃内联建议 | `Esc` | `Esc` |
| 上一个 / 下一个内联建议 | `⌥ [` / `⌥ ]` | `Alt [` / `Alt ]` |
| 触发内联建议 | `⌥ P` | `Alt P` |

**行间会话**

| 操作 | macOS | Windows/Linux |
|---|---|---|
| 打开行间会话 | `⌘ ⇧ I` | `Ctrl Shift I` |
| 接受单条更改 | `⌘ Y` | `Ctrl Y` |
| 拒绝单条更改 | `⌘ N` | `Ctrl N` |
| 接受所有建议更改 | `⌘ ⏎` | `Ctrl ⏎` |
| 拒绝所有建议更改 | `⌘ ⌫` | `Ctrl Backspace` |

### 常见卡点

| 症状 | 排查方向 |
|---|---|
| 侧边栏没有 Qoder 图标 | 安装后未重启 IDE |
| 插件市场搜不到 / 装不上 | 改走磁盘 zip 安装 |
| `⌘ I` / `⌘ L` 没反应 | 插件键位是 `⌘ ⇧ I` / `⌘ ⇧ L`，与 Desktop 不同（见 [[jb-vs-desktop]]） |
| NEXT 不出建议 | 插件设置中 NES 是否启用 → 是否登录 → 索引是否完成 → Proxy 是否正确 |
| 生成的 SQL 点执行无效 | 未提前打开目标库的 Query Console（见 [[jb-database]]） |
| AI 回中文 / 英文不符预期 | 插件设置 → 通用设置 → AI 生成回复的首选语言 |

### 下一步

- 项目约定固化：写 `.qoder/rules`（机制同 [[desktop-rules]]）与根目录 `AGENTS.md`
- 需要长程自主任务、Repo Wiki、多智能体协同：走 [[desktop-quest]] 或 [[cli-quickstart]]
- 数据库工作流：先在 IDE 建好连接，再看 [[jb-database]]

## 交叉引用

- [[jb-plugin]] — 插件形态、版本要求与设置分层的完整说明
- [[jb-ai-chat]] — 两条会话通道的能力与选择依据
- [[jb-next]] — NEXT 的触发、视图与跳转机制
- [[jb-database]] — 数据库上下文能力的启用顺序
- [[jb-vs-desktop]] — 与 Desktop 的能力与键位差异
- [[desktop-quickstart]] — Desktop 的上手路径，可对照选型
- [[cli-quickstart]] — 终端形态的上手路径

## 来源

- raw/qoderplugin/quick-start.md [official-docs] 2026-08-15
- raw/qoderplugin/keyboard-shortcuts.md [official-docs] 2026-08-15
- raw/qoderplugin/settings.md [official-docs] 2026-08-15
- raw/qoderplugin/introduction.md [official-docs] 2026-08-15
- 「常见卡点」表为综合推演，非官方排障清单 [inferred] 2026-08-15
