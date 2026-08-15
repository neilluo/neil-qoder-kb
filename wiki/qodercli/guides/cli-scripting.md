# CLI Scripting — Headless 模式与脚本化运行

> `--print`（`-p`）让 Qoder CLI 接收提示、执行、输出到 stdout 后退出，适合 Shell 脚本与 CI/CD；核心约束是**纯文本 Headless 下任何需要确认的操作默认转为拒绝**，所以权限必须预先配置。

## 概述

```shell
qoder -p "解释这个代码仓库的架构"
```

**没有人在旁边确认** —— 这是 Headless 模式所有设计的出发点：

> 纯文本 Headless 模式下，任何原本需要弹窗确认的操作会被**自动拒绝**。

所以"脚本跑起来什么都没做"通常不是 bug，而是权限没预配。

## 详细内容

### 三种输入方式

```shell
qoder -p "生成本次改动的提交信息"          # 参数传入
echo "总结昨天的所有代码变更" | qoder -p    # 标准输入传入
result=$(qoder -p "列出 src 下所有导出的函数")   # 捕获输出
echo "$result"
```

### 三种输出格式

`--output-format`（`-o`），默认 `text`：

| 格式 | 说明 | 适用 |
| --- | --- | --- |
| `text` | 纯文本结果（默认） | 直接阅读、简单脚本 |
| `json` | **单个** JSON 对象，含结果和元数据 | 程序化解析最终结果 |
| `stream-json` | **逐条**输出的 JSON 消息流 | 实时消费中间过程 |

```shell
qoder -p "解释 main.ts 的作用" --output-format json
qoder -p "重构 utils 模块" --output-format stream-json
```

输入格式用 `--input-format`，支持 `text` 与 `stream-json`。用 `stream-json` 输入时可以**通过标准输入持续发送结构化消息**——这是宿主程序驱动 Qoder 的通道。

### Headless 常用参数

| 参数 | 说明 |
| --- | --- |
| `-p, --print` | 打印响应并退出（非交互） |
| `-o, --output-format <format>` | `text` / `json` / `stream-json` |
| `--input-format <format>` | `text` / `stream-json` |
| `--max-turns <count>` | 限制单次查询的最大对话轮数 |
| `--permission-mode <mode>` | 设置权限模式 |
| `--allowed-tools <tool>` | 仅允许指定工具 |
| `--disallowed-tools <tool>` | 禁止指定工具 |
| `-m, --model <model>` | 指定模型 |
| `--session-id <id>` | 使用指定会话 id |
| `-w, --cwd <dir>` | 启动前切换工作目录 |

`--max-turns` 是 Headless 唯一的**轮次闸门**，无人值守务必设上限。

### 权限预配置：三档

```shell
# 文件编辑自动通过，Shell 命令仍被拒绝
qoder -p "重构 utils 模块" --permission-mode accept_edits

# 只放行特定工具（最小权限，推荐）
qoder -p "检查状态" --allowed-tools 'Read,Bash(git status)'

# 全部放行（仅限完全可信环境）
qoder -p "执行数据库迁移" --yolo
```

| 手段 | 边界 |
| --- | --- |
| `--permission-mode accept_edits` | 自动批准**工作目录内**的安全文件编辑 |
| `--allowed-tools` | 白名单，支持 `Bash(git status)` 这类带内容的规则 |
| `--yolo` | 等价 `--permission-mode bypass_permissions`，跳过所有确认 |

**优先用 `--allowed-tools` 白名单而不是 `--yolo`。** 规则语法与权限模式全表见 [[cli-permission-model]]。

### `ask` 在不同宿主下的两种命运

| 运行环境 | 需要确认的操作 |
| --- | --- |
| **纯文本 Headless** | **默认转为拒绝** |
| 由宿主程序通过 **stream-json 协议**驱动（如 Agent SDK） | **确认请求转交宿主程序决策** |

这是 `stream-json` 相对 `text` 最本质的差别——不只是输出格式，而是**能不能把 `ask` 交给别人回答**。要在自动化里保留人工/程序化裁决，就必须走 stream-json 协议。

### CI/CD 标准写法

```shell
export QODER_PERSONAL_ACCESS_TOKEN="your_token"

qoder -p "审查本次改动并列出潜在问题" \
  --output-format json \
  --permission-mode accept_edits \
  --max-turns 20
```

三个要素齐备：**环境变量认证** + **json 输出便于后续步骤解析** + **轮次上限**。认证见 [[cli-authentication]]。

GitHub 环境有现成组件，不必自己拼，见 [[cli-qoder-action]]。

### Worktree：脚本化隔离

多任务并行跑脚本时用 `--worktree` 避免互相覆盖：

```shell
qoder --worktree feature-a -p "实现登录修复"
```

| 事实 | 值 |
| --- | --- |
| 存放位置 | `<repo>/.qoder/worktrees/<处理后的名称>` |
| 分支名 | `worktree-<处理后的名称>` |
| 名称长度上限 | **256 字符**；`/` 转成 `+` |
| 基准分支优先级 | `origin/HEAD` → `origin/main` → 当前 `HEAD` |
| 自动复制 | `.qoder/settings.local.json` |
| 同名已存在 | **直接复用**，不重复创建 |

### `.worktreeinclude` 的精确语义

新 worktree 是干净检出，默认不含未跟踪文件。用仓库根的 `.worktreeinclude` 声明要带过去的文件（如 `.env`）。

> **关键约束：只复制「同时匹配 `.worktreeinclude` 且已被 Git 忽略」的文件。**

也就是说，**已被 Git 跟踪的文件写进 `.worktreeinclude` 是无效的**（它们本来就会随检出出现），而没被 gitignore 的未跟踪文件也不会被复制。这条双重条件是最常见的困惑来源。

完整的 worktree 并行模式见 [[cli-parallel-execution]]。

### TUI 四种输入模式（对照）

脚本化之外，交互式 TUI 有四种输入前缀，理解它们有助于判断哪些行为在 Headless 下不可用：

| 前缀 | 含义 |
| --- | --- |
| `>` | 普通提示（默认） |
| `!` | 直接执行 Shell 命令 |
| `/` | 斜杠命令 |
| `\` + ⏎ | 换行续写 |

`!` 产生的改动**不在 `/rewind` 的管辖范围内**，见 [[cli-undo-restore]]。

### 无人值守推荐组合

```shell
qoder -p "<任务>" \
  --allowed-tools '<最小白名单>' \
  --max-turns 20 \
  --output-format json \
  -s                                # 沙箱兜底
```

外加 `tools.sandboxAllowedPaths` 精确授权，见 [[cli-sandbox-network]]。需要按时间反复执行则交给 [[cli-loop-system]] 或 [[cli-cron-system]]，它们额外提供 `--max-credits` 预算上限。

## 交叉引用

- [[cli-permission-model]] — 权限模式、`--allowed-tools` 规则语法与 8 层优先级
- [[cli-authentication]] — CI 中用 PAT 认证
- [[cli-qoder-action]] — GitHub 环境的现成集成，无需手写脚本
- [[cli-parallel-execution]] — `--worktree` 隔离与并行会话
- [[cli-sandbox-network]] — 无人值守的沙箱兜底
- [[cli-loop-system]] — 需要周期执行且有预算上限时的替代方案
- [[cli-cron-system]] — 按日历时间触发
- [[cli-undo-restore]] — `!` Shell 改动不被回退覆盖
- [[cli-reference-index]] — 全部启动标志与子命令速查
- [[cli-troubleshooting]] — 脚本"没做任何事"的排查（权限 → 信任 → 认证）

## 来源

- raw/qodercli/run-in-scripts.md [official-docs] 2026-08-15
- raw/qodercli/run-tasks.md [official-docs] 2026-08-15
- raw/qodercli/cli-reference.md [official-docs] 2026-08-15
