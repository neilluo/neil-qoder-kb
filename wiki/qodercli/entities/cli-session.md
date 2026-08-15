# CLI Session — 会话、界面与运行模式

> 每次运行 `qoder` 产生一个按项目隔离的会话，记录完整历史；关键区分是 **`/clear` 与 `/new` 效果相近（都开新会话）**、**`--fork-session` 保留原会话不受影响**、**`--delete-session` 按列表序号而非 session id 删除**。

## 概述

会话是 CLI 的核心运行单元，维护对话历史、工具状态、权限模式和记忆加载结果。会话可被**继续、恢复、命名、分支、导出和清理**。

会话按项目隔离保存，每个会话有唯一 session id。存储位置：

```text
~/.qoder/projects/<项目路径经过处理后的名称>/<session-id>.jsonl     # 对话记录
~/.qoder/projects/<项目路径经过处理后的名称>/<session-id>/state.json  # 会话状态
```

用户配置目录默认 `~/.qoder`，可用 **`QODER_CONFIG_DIR`** 环境变量自定义。

## 详细内容

### 三种运行模式

| 模式 | 启动方式 | 特点 | 典型场景 |
| --- | --- | --- | --- |
| **TUI** | `qoder` | 交互式终端界面，斜杠命令、多模态输入 | 日常开发、探索、调试 |
| **Print** | `qoder -p "prompt"` | 非交互式，按格式输出后退出 | CI/CD、脚本自动化 |
| **ACP** | `qoder --acp` | Agent Client Protocol 服务端 | IDE 集成（如 Zed） |

三种模式可用的斜杠命令集合不同——ACP 只支持 4 个，见 [[cli-cloud-remote]]。脚本化用法见 [[cli-scripting]]。

### 会话生命周期命令全表

| 命令 / 参数 | 作用 |
| --- | --- |
| `qoder` | 新建会话，自动生成 session id |
| `-c, --continue` | 继续**当前项目**最近的一次会话 |
| `-r, --resume [id]` | 恢复指定会话；**无 id 时打开会话浏览器** |
| `-n, --name <name>` | 设置会话显示名 |
| `--session-id <id>` | **使用指定的 session id**，便于脚本引用固定会话 |
| `--fork-session` | 从恢复的会话创建分支 |
| `--list-sessions` | 列出可用会话 |
| `--delete-session <index>` | **按列表序号**删除会话 |
| `/new` | 会话中开始全新会话 |
| `/clear` | 清空对话历史并同样开启新会话 |
| `/rename` | 重命名当前会话 |
| `/branch` | 从当前会话创建分支 |
| `/resume` | 打开会话浏览器 |
| `/continue` | 继续最近会话 |
| `/export` | 导出当前对话到文件或剪贴板 |

```shell
qoder -n "登录重构"                                          # 命名新会话
qoder --session-id 00000000-0000-0000-0000-000000000000     # 固定 id，脚本友好
qoder -r <session-id> --fork-session                        # 从历史节点分叉
```

三条容易混淆的点：

- **`/clear` 与 `/new` 效果相近**——`/clear` 不是「只清屏」，它会开启新会话
- **`--fork-session` 从恢复的会话分叉，原会话不受影响**——用于从某个历史节点探索不同方向
- **`--delete-session` 收的是 `--list-sessions` 里的序号，不是 session id**

`--session-id` 是自动化的关键：脚本可以反复写入同一个会话而不产生一堆孤立记录。

### 上下文管理

| 操作 | 命令 |
| --- | --- |
| 清空上下文并开新会话 | `/clear` |
| 压缩上下文 | `/compact` |
| 导出对话 | `/export` |

上下文压缩在 ACP 模式同样可用。记忆与规则的加载时机见 [[cli-memory-system]]。

### TUI 输入模式

| 前缀 | 模式 | 说明 |
| --- | --- | --- |
| `>` | 对话 | 默认模式，自然语言 |
| `!` | Bash | 直接执行 shell 命令 |
| `/` | 斜杠 | 触发内置或自定义命令 |
| `\⏎` | 多行 | 长文本输入 |

### 快捷键

`/shortcuts` 查看当前列表。**具体按键在不同终端和平台上可能略有差异，以 `/shortcuts` 显示的为准。**

| 快捷键 | 作用 |
| --- | --- |
| `Enter` | 提交输入 |
| `Shift+Enter` / `Ctrl+J` | 换行（不提交） |
| `Ctrl+C` | 中断当前操作 / 清空输入 |
| `Ctrl+D` | 退出 |
| `Ctrl+A` / `Home` | 移动到行首 |
| `Ctrl+E` / `End` | 移动到行尾 |
| `Ctrl+左` / `Alt+左` | 向左移动一个单词 |
| `Ctrl+右` / `Alt+右` | 向右移动一个单词 |
| `Ctrl+W` | 删除光标前的单词 |
| `Ctrl+K` | 删除到行尾 |
| `Ctrl+U` | 删除到行首 |
| `Ctrl+P` / `Ctrl+N` | 浏览历史（上/下） |
| `Ctrl+R` | 反向搜索历史 |
| `Shift+Up` / `Shift+Down` | 向上 / 向下滚动 |
| `Ctrl+X` | **打开外部编辑器编辑输入** |
| `Ctrl+V` | 粘贴剪贴板内容 |
| `Alt+V` | **粘贴剪贴板图片** |
| `Shift+Tab` | 切换权限模式 |
| `Ctrl+Y` | 切换绕过权限模式（YOLO） |
| `Ctrl+T` | **展开查看完整任务列表** |
| `Ctrl+L` | 清屏 |

`Alt+V` 是多模态输入的入口；`Ctrl+X` 需先用 `/editor` 配置外部编辑器，适合写长提示词。`Shift+Tab` 与 `Ctrl+Y` 在 Goal 激活或 `security.disableYoloMode` 下会被锁定或跳过，见 [[cli-permission-model]]。

### 主题

```json
{
  "ui": {
    "theme": "Tokyo Night",
    "autoThemeSwitching": true
  }
}
```

17 个内置主题：`AyuDark` `AyuLight` `AtomOneDark` `Dracula` `DefaultLight` `DefaultDark` `GitHubDark` `GitHubLight` `GoogleCode` `Holiday` `ShadesOfPurple` `SolarizedDark` `SolarizedLight` `XCode` `TokyoNight` `ANSI` `ANSILight`。

`ui.autoThemeSwitching`（**默认开启**）根据终端背景色自动在默认明暗主题间切换，轮询间隔由 `ui.terminalBackgroundPollingInterval`（**默认 60 秒**）控制。自定义配色写在 `ui.customThemes`，然后在 `ui.theme` 中引用其名称。

TUI 内切换用 `/theme`。

### 状态栏

内置默认状态栏展示 `模型 · 工作区 · +N -N`，**终端宽度不足时按优先级省略低优先级段落**。

自定义状态栏用 Shell 命令生成：

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.qoder/statusline-command.sh",
    "padding": 0
  }
}
```

该命令**通过 stdin 接收会话数据 JSON**——包含会话 ID、工作目录、模型、上下文使用情况、Git 分支、Vim 模式等；**标准输出（含 ANSI 颜色）**显示在输入框下方。

`/statusline` 会借助内置能力自动读取 Shell 配置并生成脚本，底层是 `statusline-setup` 内置 Subagent，见 [[cli-tool-mcp]]。

`statusLine.colors` 可定制内置状态栏各段落颜色（`model` / `branch` / `separator` 等）。取值可以是十六进制（`#ff6600`）、ANSI 名称（`red` / `cyan`）或**自然语言色名（`ocean blue`）**。**上下文进度条忽略自定义颜色，按使用量自动变色（绿/黄/红）。**

### Vim 模式

`/vim` 切换。状态栏显示当前模式（INSERT / NORMAL）。

| 类别 | 按键 |
| --- | --- |
| 移动 | `h` / `j` / `k` / `l` |
| 词移动 | `w`（下一个词）/ `b`（上一个词）/ `e`（词尾） |
| 行首行尾 | `0` / `$` |
| 进入编辑 | `i`（插入）/ `a`（追加）/ `o`（新起一行） |
| 编辑操作 | `d`（删除）/ `c`（更改）/ `y`（复制）/ `x`（删除字符） |
| 撤销重做 | `u` / `Ctrl+R` |

注意 `Ctrl+R` 在 Vim 模式下是重做，非 Vim 模式下是反向搜索历史。

### 语音输入

`/voice` 启用，把语音转成文字输入。语音识别服务地址可用环境变量 **`QODER_ASR_URL`** 指定——这是自建 ASR 服务的唯一接入点。

### 其他界面配置项

| 配置项 | 默认值 | 说明 |
| --- | --- | --- |
| `ui.hideBanner` | `false` | 隐藏启动横幅 |
| `ui.hideFooter` | `false` | 隐藏页脚 |
| `ui.showLineNumbers` | `true` | 对话中显示行号 |
| `ui.loadingPhrases` | `off` | 加载时显示：`tips` / `witty` / `all` / `off` |
| `ui.dynamicWindowTitle` | `true` | 用状态图标动态更新终端窗口标题 |
| `ui.accessibility.screenReader` | `false` | 屏幕阅读器模式，输出纯文本（**需重启**） |

CI 环境建议 `hideBanner` + `hideFooter` + `loadingPhrases: off`，减少无意义输出。

### Worktree 隔离

`--worktree [name]` 在独立 Git worktree 中启动会话，实现同仓库并行处理多任务、避免工作目录冲突。Subagent 也可用 `isolation: worktree` 达到同样效果，见 [[cli-parallel-execution]]。

### 常用启动参数

| 参数 | 说明 |
| --- | --- |
| `-w <path>` | 指定工作区目录 |
| `--max-turns` | 限制本次查询最大对话轮数 |
| `--tools` | 限制可见工具 |
| `--allowed-tools` / `--disallowed-tools` | 预先允许 / 禁止工具 |
| `--permission-mode` | 指定权限模式 |
| `--model` | 指定模型 |
| `--output-format` | Print 模式输出格式（`text` / `json` / `stream-json`） |
| `--agent <name>` | 以某个 Subagent 作为会话主 Agent |
| `--worktree [name]` | 在独立 worktree 中启动 |

完整参数表见 [[cli-reference-index]]。

## 交叉引用

- [[cli-model]] — 会话中的模型选择与切换
- [[cli-permission-model]] — 会话权限模式与 Shift+Tab / Ctrl+Y
- [[cli-memory-system]] — 会话启动时的记忆与规则加载
- [[cli-command-system]] — 斜杠命令体系
- [[cli-tool-mcp]] — 会话可用工具集合与 `statusline-setup`
- [[cli-scripting]] — Print 模式与 `--session-id` 的自动化用法
- [[cli-cloud-remote]] — ACP 模式的能力差异
- [[cli-parallel-execution]] — worktree 与多会话并行
- [[cli-output-styles]] — 回复表达方式的定制
- [[cli-config-scope]] — `ui` / `statusLine` 配置的层级合并
- [[cli-undo-restore]] — 会话内变更的撤销与恢复
- [[cli-reference-index]] — 全部命令行参数速查

## 来源

- raw/qodercli/sessions.md [official-docs]
- raw/qodercli/interface.md [official-docs]
- raw/qodercli/acp.md [official-docs]
- raw/qodercli/cli-reference.md [official-docs]
