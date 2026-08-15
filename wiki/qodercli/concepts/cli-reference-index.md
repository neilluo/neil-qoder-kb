# Qoder CLI 参考速查索引

> 把官方 10 个 `*-reference` 页压缩成一页表格化速查：启动标志、子命令、斜杠命令分组、内置 Agent/Skills、Hook 事件、MCP 字段、插件 manifest、设置项、Goal、Loop、定时任务。

## 概述

官网新增了一批纯参考页（`cli-reference` / `slash-reference` / `builtins-reference` / `hooks-reference` / `mcp-reference` / `plugins-reference` / `settings-reference` / `goal-reference` / `loop-reference` / `scheduled-reference`）。本页只做**入口与关键值速查**，每一栏的完整语义在对应的专题页里。

命令名是 `qoder`。

## 详细内容

### 1. 启动标志（`cli-reference`）

| 分组 | 标志 |
| --- | --- |
| 通用 | `--version/-v` `--help/-h` `--debug/-d` `--cwd/-w` `--config-dir` `--add-dir` `--attachment` `--worktree [name]` |
| 模型 | `--model/-m` `--reasoning-effort` `--context-window` `--list-models` `--output-style` |
| 会话 | `--continue/-c` `--resume/-r [id]` `--session-id` `--fork-session` `--name/-n` `--list-sessions` `--delete-session <index>` |
| 非交互 | `--print/-p` `--output-format/-o {text\|json\|stream-json}` `--input-format` `--max-turns` `--max-output-tokens` `--prompt-interactive/-i` `--no-session-persistence` |
| 权限 | `--permission-mode {default\|plan\|auto\|bypass_permissions\|accept_edits\|dont_ask}` `--yolo` `--dangerously-skip-permissions` |
| 工具/MCP | `--tools` `--allowed-tools` `--disallowed-tools` `--mcp-config` `--strict-mcp-config` `--allowed-mcp-server-names` `--max-model-request-retries` |
| 沙箱 | `--sandbox/-s`（**布尔开关，不接收后端名**） |
| Agent | `--agent` `--agents` `--system-prompt` `--append-system-prompt` |
| 配置覆盖 | `--settings`（优先级最高） `--setting-sources` `--plugin-dir` |
| 远程 | `--remote` `--remote-session` `--teleport` `--remote-control` |
| 编辑器 | `--acp` |

`--tools` 特殊值：`""` 禁用全部内置工具，`default` 启用全部。

### 2. 子命令（13 个）

| 子命令 | 作用 |
| --- | --- |
| `mcp` | `add <name> -- <cmd>` / `list` / `remove <name>` |
| `plugins`（别名 `plugin`） | `list` `install`(`i`) `uninstall`(`remove`/`rm`) `enable` `disable` `update`* `validate` `marketplace`(`mp`)* |
| `skills`（`skill`） | Skill 管理 |
| `hooks`（`hook`） | Hook 管理 |
| `agents`（`agent`） | Subagent 管理 |
| `login` | 登录 |
| `commit` | 生成提交 |
| `rollback` | 回滚 |
| `update` | 升级 CLI 自身 |
| `remote-control` | 远程控制守护 |
| `status` | 状态检查 |
| `feedback` | 反馈 |
| `wiki` | 生成 RepoWiki，见 [[cli-knowledge-repo-wiki]] |
| `security scan` | L4 仓库级安全扫描（非交互），见 [[cli-authentication]] |

\* 受插件市场功能开关控制。

### 3. 斜杠命令分组（`slash-reference`，9 组）

| 组 | 命令（括号内为别名） |
| --- | --- |
| 会话与对话 | `/new` `/clear` `/continue` `/resume` `/rename` `/branch` `/export` `/copy` `/compact` `/rewind` `/quit` |
| 模型与推理 | `/model` `/effort` `/fast` `/context-window` |
| 工作模式 | `/plan` `/goal` `/loop` `/quest` `/tasks`(`/bg` `/background`) `/workflows`(`/workflow-tasks`) `/kanban` |
| 代码与审查 | `/diff` `/review` `/init` `/setup-github`（CN 不可用） |
| 配置与界面 | `/settings`(`/config`) `/theme` `/statusline` `/editor` `/vim` `/voice` `/shortcuts` |
| 扩展与工具 | `/mcp` `/tools` `/skills` `/agents` `/hooks` `/commands` `/plugins`(`/plugin`) `/marketplace`(`/market`) `/memory` |
| 内置 Skills | `/debug` `/verify` `/simplify` `/security-scan` `/run` `/run-skill-generator` `/batch` `/remember` `/mcp-config` |
| 账户与状态 | `/login`(`/signin`) `/logout`(`/signout`) `/status` `/profile` `/usage` `/upgrade` `/insights` `/privacy` `/permissions` |
| 远程与其他 | `/remote-control` `/remote-env` `/add-dir` `/context` `/docs` `/help` `/about` `/feedback` `/release-notes` |

条件性命令：`/agents` `/plan` `/workflows` `/marketplace` 需功能开关；`/skills` 需管理员权限；`/mcp` 被禁用时提示；`/setup-github` 在 CN 区不可用。

官方清单与本地实测清单的差异对账见 [[cli-command-system]]。

### 4. 内置 Subagent 与 Skills（`builtins-reference`）

5 个内置 Subagent：

| 名称 | 限制 | 用途 |
| --- | --- | --- |
| `general-purpose` | — | 默认。复杂搜索、多文件分析、调用链追踪 |
| `Explore` | 只读 | 快速代码探索，用更偏探索的轻量模型配置 |
| `Plan` | 只读 | 只读方案设计，继承会话模型 |
| `statusline-setup` | 仅 TUI | 配置自定义状态栏 |
| `qoder-guide` | 仅 TUI + 只读 | 回答 Qoder CLI 自身用法 |

11 个 Bundled Skills：`loop` `remember` `run` `run-skill-generator` `batch` `debug` `quest` `verify` `security-scan` `simplify` `mcp-config`。

`agents.overrides` 可覆盖内置 Subagent 的模型/工具或直接禁用。详见 [[cli-subagent]]、[[cli-skill]]。

### 5. Hook 事件与 Handler（`hooks-reference`）

官方 27 个事件、4 种 Handler（`command` / `http` / `prompt` / `agent`）。退出码 `0` 成功 / `2` 阻塞 / 其他 非阻塞错误。

事件全表、Handler 字段、通用 stdin 字段以及**官方 27 / 官方指南 23 / 本地实测 30 的三方差异对账**见 [[cli-hook-system]]。

### 6. MCP 参考（`mcp-reference`）

传输类型：`stdio`（默认） `sse` `http`/`streamable-http` `ws` `sdk`。

通用可选字段：`timeout`（毫秒） `type` `description` `trust` `includeTools` `excludeTools` `disabled` `alwaysAllow` `oauth`。

配置作用范围覆盖顺序（后者覆盖前者）：用户级 `~/.qoder/settings.json` → 项目级 `settings.json` → 项目级 `.mcp.json` → 本地级 `settings.local.json` → CLI 参数。

项目级默认需逐个批准，`mcp.enableAllProjectMcpServers` / `mcp.enabledProjectMcpServers` 可跳过。懒加载开启后只暴露 `mcp_list` / `mcp_get` / `mcp_call` 三个 meta 工具。字段全表见 [[cli-tool-mcp]]。

### 7. 插件 manifest（`plugins-reference`）

manifest 路径 `.qoder-plugin/plugin.json`（可省略），**仅 `name` 必填**（kebab-case）。

组件声明字段：`commands` `agents` `skills` `outputStyles` `workflowsPath`/`workflowsPaths` `hooks` `mcpServers` `userConfig` `settings`（`settings` 当前仅支持 `agent` 键）。

约定目录：`commands/` `agents/` `skills/<name>/SKILL.md` `hooks/hooks.json` `output-styles/` `workflows/` `bin/`（加入 PATH） `.mcp.json`（兼容 `mcp.json`，同时存在时 `.mcp.json` 优先且不合并）。

`marketplace.json` 必需字段：`name` `owner` `plugins`。插件条目 `strict` 默认 `true`。详见 [[cli-plugin]]。

### 8. 设置与环境变量（`settings-reference`）

配置优先级 5 级；JSON Schema 位于 `schemas/settings.schema.json`。

常用环境变量：

| 变量 | 作用 |
| --- | --- |
| `QODER_PERSONAL_ACCESS_TOKEN` | PAT 认证，优先级高于 `/login` |
| `QODER_CONFIG_DIR` | 覆盖配置目录（默认 `~/.qoder`） |
| `QODER_MODEL` / `QODER_SUBAGENT_MODEL` | 指定主模型 / Subagent 模型 |
| `QODER_WORKING_DIR` | 工作目录 |
| `QODER_SESSION_ID` / `QODER_SESSION_NAME` | 会话 id / 名称 |
| `QODER_PERMISSION_MODE` | 权限模式 |
| `QODER_APPEND_SYSTEM_PROMPT` | 追加系统提示 |
| `QODER_MCP_LAZY` | MCP 懒加载 |
| `QODER_SANDBOX` `QODER_SANDBOX_IMAGE` `QODER_SANDBOX_IMAGE_DEFAULT` `QODER_SANDBOX_PROXY_COMMAND` `SANDBOX` | 沙箱后端与镜像 |
| `QODER_MEMORY` / `QODER_MEMORY_USER` | 记忆开关 |
| `QODER_AGENT_TEAMS` | 开启 Agent Teams（Beta） |
| `QODER_FEATURE_CROSS_SESSION` | 开启跨会话消息（Beta） |
| `HTTP_PROXY` `HTTPS_PROXY` `NO_PROXY` `NODE_EXTRA_CA_CERTS` `SSL_CERT_FILE` | 网络与证书 |

Hook 运行时注入：`QODER_PROJECT_DIR` `QODER_PLUGIN_ROOT` `QODER_PLUGIN_DATA`。

分组化配置项全表见 [[cli-config-scope]]。

### 9. Goal（`goal-reference`）

6 个子命令：`/goal set <objective> [--turns N]` `status` `clear` `pause` `resume` `take`。

7 个状态字段：`objective` `status`（`Active` / `Paused` / `TurnLimited`） `maxTurns` `turnsUsed` `timeUsedSeconds` `ownerSessionId` `planWasActive`。

`set` / `resume` 会自动切到 `auto` 权限模式并锁定 `Shift+Tab`；进程意外终止后 `Active` 降级为 `Paused`。详见 [[cli-goal-system]]。

### 10. Loop（`loop-reference`）

标记：`--durable` / `--durable <N>d` / `--permanent`(`-p`) / `--max-turns <N>` / `--max-credits <N>`（可小数）。

间隔单位 `s` / `m` / `h` / `d`，**最小调度粒度 1 分钟**（`ceil(N/60)`）。落盘 `.qoder/scheduled_tasks.json`，含 `fireCount` `creditsUsed` `maxTurns` `maxCredits`。详见 [[cli-loop-system]]。

### 11. 定时任务（`scheduled-reference`）

标准 5 字段 cron，**按 CLI 本地时区解释**；支持 `*` `N` `*/N` `N-M` `N,M`；**不支持** `L` `W` `?` 与名称别名。日与周几同时限定时取"或"语义。

`.qoder/scheduled_tasks.json` 字段：`id`（8 位十六进制） `cron` `prompt` `createdAt` `lastFiredAt` `recurring`。

限制：任务上限 **50** 个；循环任务创建后 **7 天**自动过期；抖动调度（循环任务最多后延间隔的 10%，上限 15 分钟；一次性任务对齐 30 分钟边界时最多提前 90 秒）；同一项目目录由文件锁保证单进程驱动。详见 [[cli-cron-system]]。

## 交叉引用

- [[cli-command-system]] — 斜杠命令官方清单与实测清单的对账
- [[cli-hook-system]] — Hook 事件全表与三方差异
- [[cli-config-scope]] — 配置层级与全量配置项
- [[cli-tool-mcp]] — MCP 字段与工具体系
- [[cli-plugin]] — 插件结构与安装作用域
- [[cli-subagent]] — 内置与自定义 Subagent
- [[cli-skill]] — Skill 定义与加载
- [[cli-goal-system]] — Goal 状态机
- [[cli-loop-system]] — Loop 双模式
- [[cli-cron-system]] — 定时任务调度
- [[cli-session]] — 会话参数与存储
- [[cli-troubleshooting]] — 按症状排障
- [[cli-glossary]] — 官方术语表

## 来源

- raw/qodercli/cli-reference.md [official-docs] 2026-08-15
- raw/qodercli/slash-reference.md [official-docs] 2026-08-15
- raw/qodercli/builtins-reference.md [official-docs] 2026-08-15
- raw/qodercli/hooks-reference.md [official-docs] 2026-08-15
- raw/qodercli/mcp-reference.md [official-docs] 2026-08-15
- raw/qodercli/plugins-reference.md [official-docs] 2026-08-15
- raw/qodercli/settings-reference.md [official-docs] 2026-08-15
- raw/qodercli/goal-reference.md [official-docs] 2026-08-15
- raw/qodercli/loop-reference.md [official-docs] 2026-08-15
- raw/qodercli/scheduled-reference.md [official-docs] 2026-08-15
- raw/qodercli/built-ins.md [official-docs] 2026-08-15
