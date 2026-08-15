# CLI Parallel Execution — 并行任务与跨会话消息

> 并行有两条路：**Worktree** 把互不相关的任务放进独立 Git 检出（隔离），**跨会话消息**（Beta）让同机同用户的多个会话互相发现并投递消息（协作）。后者的安全模型是全篇重点。

## 概述

| 手段 | 解决什么 | 稳定性 |
| --- | --- | --- |
| **Worktree** (`--worktree`) | 多任务共用一个目录会互相覆盖 | 正式 |
| **后台 Agent / `/tasks`** | 单个复杂任务内的子任务并行 | 正式 |
| **Subagent + `isolation: worktree`** | 子代理需要独立检出改文件 | 正式 |
| **跨会话消息**（`SendMessage` / `ListAgents` / `/peers`） | 两个会话之间传任务、传文件、问问题 | **Beta**，仅 macOS / Linux |

前三个是**隔离**，最后一个是**协作**。

## 详细内容

### Worktree 隔离

```shell
qoder --worktree feature-a
qoder --worktree feature-a "实现登录修复"
qoder --worktree                          # 自动生成名称
```

- 命名 worktree 放在 `<repo>/.qoder/worktrees/<处理后的名称>`，并创建对应临时分支
- **同名 worktree 已存在时直接复用**，不重复创建
- 要求在 Git 仓库中运行且本地已装 Git

### 并行会话模式

```shell
# 终端 1
qoder --worktree feature-a "实现登录修复"
# 终端 2
qoder --worktree feature-b "重构日志模块"
```

每个会话有自己的工作树和分支，改动彼此隔离，完成后分别提交或合并。

### Subagent 的 worktree 隔离

在 Markdown Subagent 定义中加：

```yaml
isolation: worktree
```

结束时的清理规则：**干净的 Subagent worktree 自动删除，有改动的保留。** 见 [[cli-subagent]]。

### 恢复与清理

会话结束时 Qoder 会打印 worktree 路径和恢复该会话的命令。交互式退出会检查未提交文件与新增提交：干净的可自动删除，有本地文件或提交时让你选择。

手动清理：

```shell
git worktree remove <worktree-path>
git branch -d worktree-<处理后的名称>
```

**新 worktree 是干净检出，默认不含未跟踪文件。** 需要 `.env` 这类文件时用仓库根的 `.worktreeinclude` 声明，见 [[cli-scripting]]。

### 跨会话消息：开启方式

> **Beta，默认关闭。依赖 Unix domain socket，仅 macOS / Linux。**
> ```bash
> QODER_FEATURE_CROSS_SESSION=1 qoder
> ```
> 或写进用户级 `$HOME/.qoder/.env`（改完需重启）。

### 工作方式

每个会话监听一个私有 socket，并登记到当前用户的会话注册表；其他会话读注册表发现 peer 后直连投递。

```text
会话 A（终端 1）                 会话 B（终端 2）
+-- 监听自己的 socket            +-- 监听自己的 socket
+-- ListAgents  --------------> 读注册表，发现 B
`-- SendMessage --------------> 投递到 B 的下一轮对话
```

socket 及其目录**只有你自己的用户账号可读**——同机其他用户既看不到也连不上。

### peer 命名与 handle

`ListAgents` / `/peers` 的列表分两组：会话内部的 agent，和机器上其他 peer 会话。

```text
Peer sessions:
- api-service — interactive, idle, started 12m ago, cwd /home/dev/api, handle -3f
- api-7c — interactive, busy, started 3m ago, cwd /home/dev/api
- web-2b — interactive, idle, started 40m ago, cwd /home/dev/web
```

**名字 = 会话当前标题**，因此 `/rename` 或 Agent 重拟标题都会改名。

**状态列 4 个值**：

| 值 | 含义 |
| --- | --- |
| `busy` | Agent 正在工作 |
| `waiting` | 正在请求确认 |
| `shell` | 用户在 shell 提示符 |
| `idle` | 其余情况 |

**handle 是稳定地址**：由会话监听的 socket 推导，在每个会话的列表里都一样，**会话改名也不变**。未命名会话显示为「工作目录名 + handle」（`api-7c`），否则同目录下的会话会全部同名而无法寻址。已命名会话的名字里不含 handle，所以那一行单独标出 `handle -3f`。

要可靠寻址就**用 handle，不要用名字**。

### 收件策略：`security.crossSessionInbound`

| 值 | 行为 |
| --- | --- |
| `accept` | 投递到该会话的下一轮对话 |
| `hold` | 扣留待复核，**批准前 Agent 完全看不到** |
| `refuse` | 一律拒收，不投递，**也不会把任何附件写入磁盘** |

**未设置时的回退取决于本会话怎么处理权限**——这是整个设计里最精巧的一处：

| 会话类型 | 回退行为 | 理由 |
| --- | --- | --- |
| 绕过权限检查（YOLO / bypass） | **hold** | 否则 peer 要求的任何操作都直接执行，不再有确认 |
| 仍会弹确认 | **accept** | peer 无法借它跳过它自己也要面对的检查 |
| 无人可复核（显式 socket 路径启动的非交互式会话） | **refuse** | 本该被扣留的消息改为直接拒收，让发送方立刻得到答复而不是等一场不可能发生的复核 |

这类无人值守会话若本就应该接受 peer 指令，**必须显式设 `accept`**——你自己配置的值在这种会话里始终被尊重。

**项目级设置只能收紧不能放松**：仓库提交的设置可以把 `accept` 收紧成 `hold`，但不能把 `hold` 放宽成 `accept`。正因为仓库设置能覆盖你的选择，`/peers` **始终告知当前生效的策略及其来源文件**。

### 扣留消息的批准询问

被自动判定为不可信而扣留时，会话会直接问你（询问文案会说明发送方名字与地址**未经验证**）。

关键行为：

- 这个询问是**本会话最后才显示的东西**，绝不打断正在进行的权限确认或对话框；只在没有其他东西需要你回答时出现
- **同一时间只问一条，且只在屏幕空闲时问**。期间到达的消息继续扣留，用 `/peers` 复核
- 已打开的询问若被其他东西遮挡，会**退回队列**而不是在遮挡后面耗完时限
- 正文**经过截断**（批准后投递完整原文）；附件只显示数量（消息到达时就已复制，拒绝时删除）

超时由 `general.dialogExpiry` 决定，默认 **5 分钟**。超时后消息被丢弃，并告知发送方是**「超时」而不是「被拒绝」**——这个区别足以让发送方 Agent 做出不同处理。

`general.dialogExpiry: never` 会取消其他对话框的时限，**但不取消这一个**，避免一条无人应答的询问让之后所有消息都失去被询问的机会。

**因你自己配 `hold` 而扣留的消息静默入队，不询问**（你的长期指令不是一个问题）；但**来自仓库设置的 `hold` 会询问**——值一样，可这是仓库替你做的决定，所以要摆到你面前。

### `/peers` 复核

```text
/peers                        # 策略 + 可触达 peer + 待复核消息
/peers approve ab12cd34
/peers deny ab12cd34
```

**第一行始终说明当前生效的收件策略及其来源。** 消息完全没到达时尤其要先看这行——**仓库设置的 `refuse` 不会产生任何被扣留的消息来解释自己**。

每条扣留消息显示 id、发送方（以 handle 标识）、扣留原因、内容预览，并说明那个地址上是否仍有可触达的会话。

> `/peers` 出现在 `cross-session-messaging.md`，但**未收录进官方 `slash-reference.md`** [disputed]，见 [[cli-command-system]]。

### peer 消息的能力边界

peer 消息被当作**同事的请求**而不是你本人的指令：

- **永远不构成**你对某个待确认权限提示的批准
- 消息开头的 `/` 是**纯文本，不会被当作斜杠命令执行**
- **权限边界按会话隔离**——某个 peer 的操作被拒后转而请求另一个会话代为执行，接收方 Agent 会拒绝并向你反馈

### 安全模型（必读）

隔离**只依赖文件权限**。在你的用户边界之内，**发送方自报的名字没有密码学校验**，任何已经以你身份运行的进程都能冒充任意 peer。

官方给出的可信度定义：**「等同于以你的账号运行的一切」**。因此**权限较高的会话优先用 `hold`**。

### 发送与失败报告

Agent 用**和给 teammate 发消息相同的 `SendMessage` 工具**，只是收件人换成 peer 名字。可用绝对路径附带文件，文件会被复制到接收方。

发送结果**如实报告**：peer 在列出之后、发送之前退出了，返回结果会说明并建议重新列一次，而不是假装成功。

同一个 `SendMessage` 在会话内部用于 teammate 通信，见 [[cli-agent-team]]。

### 两个相关设置项

| 设置项 | 取值 | 默认 |
| --- | --- | --- |
| `security.crossSessionInbound` | `accept` / `hold` / `refuse` | 按权限模式回退 |
| `general.dialogExpiry` | `60s` / `5m` / `10m` / `never`。**只从你自己的设置读取，不从仓库设置读取** | `5m` |

## 交叉引用

- [[cli-agent-team]] — `SendMessage` 的会话内用法；Agent Team 与跨会话消息的关系
- [[cli-permission-model]] — 收件策略的回退完全由权限模式决定
- [[cli-subagent]] — `isolation: worktree` 与子代理并行
- [[cli-task-tracker]] — `/tasks` 查看后台任务
- [[cli-scripting]] — `.worktreeinclude` 与 worktree 完整生命周期
- [[cli-session]] — 会话标题、`/rename` 与 handle 的关系
- [[cli-config-scope]] — 「项目级只能收紧不能放松」在配置体系中的定位
- [[cli-command-system]] — `/peers` 未进官方清单的差异记录
- [[cli-reference-index]] — `--worktree`、`QODER_FEATURE_CROSS_SESSION` 速查

## 来源

- raw/qodercli/parallel-tasks.md [official-docs] 2026-08-15
- raw/qodercli/cross-session-messaging.md [official-docs] 2026-08-15
- raw/qodercli/run-tasks.md [official-docs] 2026-08-15
