# CLI Quickstart — 安装、上手与执行原理

> 安装 → 登录 → 第一次任务的完整路径，加上 **Agent 主循环**的工作原理；关键环境要求是 **npm 安装需 Node.js >= 20.0.0**、**Windows arm64 暂不支持**。

## 概述

Qoder CLI 是终端中的 AI Coding Agent。它不是「一次性生成」，而是一个**循环**：接收请求 → 规划下一步 → 调用工具 → 观察结果 → 继续或结束。正因为是循环，它才能处理多步骤、跨文件、边执行边验证的复杂任务。

环境要求：

| 项目 | 要求 |
| --- | --- |
| 操作系统 | macOS、Linux、Windows（**推荐 Windows Terminal**） |
| CPU 架构 | arm64、amd64 |
| Node.js | **仅 npm 安装方式需要 >= 20.0.0** |

> **Windows (arm64) 暂时不支持。**

## 详细内容

### Step 1：安装

**安装脚本（推荐）**——自动下载与当前系统匹配的版本并配置可执行文件：

```shell
# macOS / Linux
curl -fsSL https://qoder.com/install | bash

# Windows PowerShell
irm https://qoder.com/install.ps1 | iex

# Windows CMD
curl -fsSL https://qoder.com/install.cmd -o install.cmd && install.cmd
```

**npm 安装**（需已有 Node.js >= 20.0.0）：

```shell
npm install -g @qoder-ai/qodercli            # 默认
npm install -g @qoder-ai/qodercli@latest     # 稳定版
npm install -g @qoder-ai/qodercli@beta       # Node 原生兼容版（预览）
```

> **`beta` 是 Node 原生兼容版的预览渠道，版本号可能低于稳定版。** 无特殊需要请装稳定版。

注意 npm 包名是 `@qoder-ai/qodercli`，但**可执行命令是 `qoder`**——这是最容易混淆的一处命名，术语约定见 [[cli-glossary]]。

### Step 2：验证与首次运行

```shell
qoder --version     # 打印版本号即安装成功
```

**提示找不到命令 → 检查安装目录是否已加入系统 `PATH`。** 详细排查见 [[cli-troubleshooting]]。

在任意项目根目录运行 `qoder` 进入默认的交互式（TUI）模式。首次运行会引导登录。

### Step 3：登录

| 方式 | 适用场景 | 操作 |
| --- | --- | --- |
| 浏览器登录 | 日常使用 | `qoder login`，按终端提示完成认证 |
| 环境变量 | CI/CD、IDE 集成 | `export QODER_PERSONAL_ACCESS_TOKEN="..."` |

Token 获取地址：`https://qoder.com/account/integrations`。完整认证与安全说明见 [[cli-authentication]]。

### Step 4：第一次任务（三步）

**① 让 CLI 理解项目**：

```text
帮我梳理这个项目的整体架构和主要模块
```

CLI 会自主搜索和读取相关文件，给出**带文件位置**的解释，可以顺着回答继续追问。

> 建议顺手输入 **`/init`** 生成 `AGENTS.md` 记忆文件，让后续会话记住项目约定，见 [[cli-memory-system]]。

**② 做一个小改动**：

```text
给 <某个函数> 补一个单元测试，并运行验证
```

执行有副作用的操作（写文件、运行命令）前会根据权限设置确认，见 [[cli-permission-model]]。

**③ 审查并提交**：

```text
/review                       # 评审本地代码改动
帮我生成提交信息并提交这次改动
```

更多场景化提示词见 [[cli-best-practices]]。

### 常用操作速查

| 输入 | 作用 |
| --- | --- |
| `!` | Bash 模式，直接运行 shell 命令 |
| `/` | 打开斜杠命令列表 |
| `/help` | 显示 TUI 帮助 |
| `/status` | **查看版本、模型、账号与 API 连通性** |
| `/usage` | 查看 Credits 使用情况 |
| `/resume` | 查看并恢复历史会话 |
| `/quit` | 退出 TUI |

`/status` 是排障第一站——它一次给出版本、模型、账号和连通性四项信息。

### 非交互式起步

```shell
qoder -p "解释这个项目的架构"      # Print 模式
qoder -w /path/to/project        # 指定工作区
```

脚本化完整用法见 [[cli-scripting]]。

### Agent 主循环（五步）

```text
1. 接收请求    读取输入，结合对话历史、项目说明、记忆理解意图
2. 规划下一步  决定是先读文件、搜索代码、直接修改，还是运行命令验证
3. 调用工具    读写文件、执行 Shell、搜索代码、检索网页
4. 观察结果    把工具返回结果重新纳入上下文
5. 继续或结束  未完成回到第 2 步；完成则给出总结
```

循环终止条件三种：**任务完成 / 达到轮数上限 / 你主动中断**。

`--max-turns` 限制单次运行的最大对话轮数——**自动化场景防无限循环的主要手段**，见 [[cli-scripting]]。

### 四个协同要素

| 要素 | 职责 |
| --- | --- |
| **Agent** | 只负责思考和决策，本身不接触外部世界 |
| **工具** | 所有对外部世界的实际操作；分文件类 / 执行类 / 搜索类（Grep、Glob）/ 信息类（Web 搜索、抓取） |
| **权限** | **每次工具调用前**做一次检查，结果只有 allow / ask / deny 三种 |
| **上下文** | 每次会话重新构造，来自三个层面 |

**`ask` 在不同运行环境的归宿不同**：交互式终端弹窗确认；**Headless 模式把 `ask` 转为拒绝**；SDK 和 IDE 集成把决策交给宿主程序。这条决定了脚本化时必须预先放行，见 [[cli-permission-model]]。

上下文的三个层面：

| 层面 | 内容 | 生命周期 |
| --- | --- | --- |
| **对话上下文** | 当前会话的历史消息、工具调用和结果 | 随对话累积，靠 Compact 管理 |
| **项目说明** | `AGENTS.md`、rules 等静态记忆 | 由你或团队维护 |
| **长期记忆** | 团队约定与可选的自动记忆 | 跨会话保留 |

三者区别与协作见 [[cli-memory-system]]。

### 扩展方向

内置工具之外的三条扩展路径：**MCP** 接入外部工具（[[cli-tool-mcp]]）、**Skills** 加载领域说明（[[cli-skill]]）、**Subagents** 扩展 Agent 能力（[[cli-subagent]]）。

### 六种工作方式

基础交互式循环之外：

| 方式 | 适用 | 详见 |
| --- | --- | --- |
| **Plan** | 先规划再执行 | [[cli-plan-mode]] |
| **Goal** | 持续达成目标 | [[cli-goal-system]] |
| **定时任务** | 按日历计划触发 | [[cli-cron-system]] |
| **`/loop`** | 按固定间隔重复 | [[cli-loop-system]] |
| **Workflow** | 多 Agent 协作 | [[cli-workflow-engine]] |
| **Headless** | 脚本与 CI | [[cli-scripting]] |

### 升级

自动升级**默认开启**。手动升级三种方式：

```shell
qoder update                                              # 内置更新命令
curl -fsSL https://qoder.com/install | bash -s -- --force  # 安装脚本强制重装（macOS/Linux）
npm install -g @qoder-ai/qodercli@latest                  # npm
```

Windows 的脚本升级与安装命令相同（PowerShell `irm ... | iex`；CMD 下载 `install.cmd` 执行）。

禁用自动升级：

```json
{
  "general": {
    "enableAutoUpdate": false
  }
}
```

写在 `~/.qoder/settings.json`。作用范围与生效顺序见 [[cli-config-scope]]。

### 卸载

| 安装方式 | 卸载 |
| --- | --- |
| npm | `npm uninstall -g @qoder-ai/qodercli` |
| 安装脚本 | 删除脚本放置的可执行文件，并从 `PATH` 移除对应目录 |

要同时清理配置和本地数据，删除配置目录（默认 `~/.qoder`）。

> **删除前确认其中没有需要保留的会话、记忆或设置。** 若设置过 `QODER_CONFIG_DIR`，删除的是该变量指向的目录。

会话与记忆的实际存储位置见 [[cli-session]] 与 [[cli-memory-system]]。

## 交叉引用

- [[cli-authentication]] — 登录方式、Token 与安全
- [[cli-session]] — 三种运行模式与界面快捷键
- [[cli-command-system]] — 全部斜杠命令
- [[cli-memory-system]] — `/init` 与 `AGENTS.md`
- [[cli-permission-model]] — allow / ask / deny 三分判定
- [[cli-tool-mcp]] — 内置工具与 MCP 扩展
- [[cli-model]] — 模型选择与切换
- [[cli-best-practices]] — 常见开发任务的提示词
- [[cli-troubleshooting]] — 安装与命令找不到的排查
- [[cli-scripting]] — Print 模式与 `--max-turns`
- [[cli-plan-mode]] — 六种工作方式的选择
- [[cli-config-scope]] — `general.enableAutoUpdate` 等配置的层级
- [[cli-glossary]] — 包名与命令名的术语约定

## 来源

- raw/qodercli/installation.md [official-docs]
- raw/qodercli/quickstart.md [official-docs]
- raw/qodercli/how-it-works.md [official-docs]
- raw/qodercli/overview.md [official-docs]
- raw/_archive/qodercli/quick-start.md [official-docs]（源已下线，内容并入 `quickstart.md`）
- raw/_archive/qodercli/using-cli.md [official-docs]（源已下线，内容并入 `run-tasks.md` / `working-modes.md` / `interface.md`）
