# CLI Config Scope — 配置层级、合并顺序与关键配置项

> 三层 `settings.json`（用户 / 项目 / 本地）+ 命令行 `--settings` 共 5 级优先级深度合并；项目级与本地级配置**只在目录被信任时才加载**；本页同时给出按分组的关键配置项与全部 Qoder 环境变量。

## 概述

配置分三个**使用范围**，先想清楚"这条设置属于谁"再决定写哪一层：

| 范围 | 文件 | 适合内容 | 随项目提交 |
| --- | --- | --- | --- |
| **个人** | `~/.qoder/settings.json` | 跨所有项目的个人偏好：主题、界面、个人默认模型、自动升级 | 否 |
| **项目** | `<项目>/.qoder/settings.json` | 团队共享约定：权限规则、目录信任策略、项目级模型、MCP / Hooks | **是** |
| **本地** | `<项目>/.qoder/settings.local.json` | 当前机器上的项目私有设置：本地服务地址、个人临时覆盖 | 否（应进 `.gitignore`） |

三步决策：

1. **跨所有项目**都想要的个人偏好 → 个人配置
2. **团队应当统一**的项目约定 → 项目配置，提交到仓库
3. **只在我这台机器**上、不影响他人 → 本地配置，加 `.gitignore`

## 详细内容

### 5 级合并优先级

从低到高，**高优先级覆盖低优先级**：

```
1. 内置默认值（Schema 默认）
2. 用户级   ~/.qoder/settings.json
3. 项目级   <项目>/.qoder/settings.json
4. 本地级   <项目>/.qoder/settings.local.json
5. 命令行   --settings <file>          ← 最高
```

### 合并方式：深度合并

**不是整体替换**：

| 值类型 | 合并规则 |
| --- | --- |
| **对象** | 逐字段递归合并，只覆盖出现的字段，其余保留低优先级的值 |
| **单值**（字符串/数字/布尔） | 高优先级直接覆盖 |
| **数组** | 部分配置项（禁用列表、排除列表）走**并集合并 + 去重**；其余数组**默认按覆盖处理** |

实用推论：**项目级只需写想覆盖的字段，不必复制整份用户配置。**

数组那一行是最容易出错的地方——同一个数组配置项在不同层的行为不一致（并集 vs 覆盖），取决于具体是哪个配置项。改数组类配置时用 `/settings` 面板确认最终生效值。

### 文件夹信任的强约束

**项目级与本地级配置只在当前工作目录被信任时才应用。** 未信任时 Qoder CLI **只加载用户级配置**，完全忽略项目内的 `settings.json` 与 `settings.local.json`。

由 `security.folderTrust.enabled`（**默认开启**）控制。

这是"我明明在项目里配了，但完全不生效"的第一嫌疑，排查步骤见 [[cli-troubleshooting]]。

### 文件格式

JSON，顶层为对象，大多按分组嵌套，**少数配置项直接在顶层**（`outputStyle`、`language`、`agent`、`mcpServers`、`hooks`、`enabledPlugins`、`autoMemoryEnabled`、`vpcInstanceName`、`agentsMdExcludes`）。

```json
{
  "outputStyle": "concise",
  "ui": { "theme": "Tokyo Night", "autoThemeSwitching": true },
  "model": { "name": "auto", "maxSessionTurns": -1 },
  "tools": { "useRipgrep": true }
}
```

三条格式特性：

- **允许注释**（解析时忽略），方便给团队约定写说明
- **值中可以引用环境变量**，运行时解析替换
- 部分配置项**需重启**才生效

### `.qoder/` 目录结构

项目根的 `.qoder/` 不只放设置：

| 内容 | 说明 |
| --- | --- |
| `settings.json` / `settings.local.json` | 项目级 / 本地级配置 |
| `rules/` | 按主题拆分的规则文件，见 [[cli-memory-system]] |
| `skills/` | 项目级 Skills，见 [[cli-skill]] |
| `worktrees/` | `--worktree` 创建的隔离工作树，见 [[cli-parallel-execution]] |
| `scheduled_tasks.json` | 定时任务定义，见 [[cli-cron-system]] |

用户级数据（`settings.json`、认证状态、插件）放在用户配置目录，默认 `~/.qoder`。

> **`QODER_CONFIG_DIR` 只能改用户配置目录；项目级 `.qoder` 始终位于项目根目录下**，无法重定向。

### 顶层配置项

| 配置项 | 类型 | 默认 | 需重启 | 说明 |
| --- | --- | --- | --- | --- |
| `mcpServers` | object | `{}` | 是 | MCP 服务器配置 |
| `autoMemoryEnabled` | boolean | `false` | 是 | 交互式会话启用自动记忆 |
| `outputStyle` | string | — | 是 | 输出风格名。兼容 `general.outputStyle`，**顶层优先** |
| `language` | string | — | 是 | AI 回复首选语言（如 `"Chinese"`） |
| `vpcInstanceName` | string | — | 是 | VPC 私有部署实例名（**仅 CN 版**） |
| `agent` | string | — | 是 | 主线程使用的 Agent 名 |
| `enabledPlugins` | object | `{}` | 是 | 插件启用映射（插件 ID → bool） |
| `hooks` | object | `{}` | **否** | 按事件配置的 Hooks |
| `agentsMdExcludes` | string[] | `[]` | 是 | glob 排除项目级/本地级记忆文件，**仅支持手工配置** |

`hooks` 是少见的**不需重启**的顶层项，改完即时生效。

### general（通用）

| 配置项 | 默认 | 需重启 | 说明 |
| --- | --- | --- | --- |
| `general.preferredEditor` | — | 否 | 打开文件的首选编辑器 |
| `general.vimMode` | `false` | 否 | Vim 键位 |
| `general.defaultPermissionMode` | `default` | 否 | 6 值之一，见 [[cli-permission-model]] |
| `general.enableAutoUpdate` | `true` | 否 | 自动更新 |
| `general.enableNotifications` | `false` | 否 | 运行事件通知 |
| `general.maxAttempts` | `10` | 否 | 主对话模型请求最大尝试次数（**不超过 10**） |
| `general.retryFetchErrors` | `true` | 否 | `fetch failed` 类网络异常自动重试 |
| `general.fileCheckpointing.enabled` | `true` | **是** | 文件检查点（代码回溯），见 [[cli-undo-restore]] |
| `general.plan.enabled` | `true` | **是** | Plan 模式开关，见 [[cli-plan-mode]] |
| `general.plan.directory` | 系统临时目录 | 是 | 计划产物存放目录 |
| `general.plan.modelRouting` | `true` | 否 | Plan / 实现阶段**自动切换模型** |
| `general.sessionRetention.enabled` | `true` | 否 | 会话自动清理 |
| `general.sessionRetention.maxAge` | `30d` | 否 | 自动删除早于此时长的会话 |
| `general.sessionRetention.minRetention` | `1d` | 否 | **最小保留期（安全下限）** |
| `general.dialogExpiry` | `5m` | 否 | 对话框超时。**只从你自己的设置读取，不从仓库设置读取**，见 [[cli-parallel-execution]] |

`general.plan.modelRouting` 默认开启，意味着 Plan 阶段和实现阶段可能用**不同模型**——排查"为什么模型和我配的不一样"时要考虑这一项。

### context（上下文与记忆发现）

| 配置项 | 默认 | 需重启 | 说明 |
| --- | --- | --- | --- |
| `context.fileName` | `AGENTS.md` | 否 | 载入内存的上下文文件名（可数组） |
| `context.importFormat` | — | 否 | 记忆导入格式：`tree` / `flat` |
| `context.discoveryMaxDirs` | `200` | 否 | 记忆发现最大目录数 |
| `context.memoryBoundaryMarkers` | `['.git']` | **是** | 记忆**向上**发现的边界标记 |
| `context.loadMemoryFromIncludeDirectories` | `false` | 否 | 从额外可信目录加载记忆 |
| `context.fileFiltering.respectGitIgnore` | `true` | 是 | 搜索遵循 `.gitignore` |
| `context.fileFiltering.enableRecursiveFileSearch` | `true` | 是 | `@` 引用补全递归搜索 |

`memoryBoundaryMarkers` 默认 `.git` 解释了一个常见现象：monorepo 里子包的 `AGENTS.md` 能被找到，但再向上到仓库外就停了。见 [[cli-memory-system]]。

### tools（工具）

| 配置项 | 默认 | 需重启 | 说明 |
| --- | --- | --- | --- |
| `tools.sandbox` | — | 是 | 沙箱环境（string/boolean/object），见 [[cli-sandbox-network]] |
| `tools.sandboxAllowedPaths` | `[]` | 是 | 沙箱额外可访问路径 |
| `tools.sandboxNetworkAccess` | `false` | 是 | 沙箱是否可联网 |
| `tools.useRipgrep` | `true` | 否 | 用 ripgrep 做内容搜索 |
| `tools.shell.inactivityTimeout` | `300` | 否 | Shell 命令无输出超时（秒） |
| `tools.core` | — | 是 | 内置工具**白名单**，仅允许列出的工具 |
| `tools.exclude` | — | 是 | 从发现中排除的工具名 |

### security（安全）

| 配置项 | 默认 | 说明 |
| --- | --- | --- |
| `security.folderTrust.enabled` | `true` | 文件夹信任（需重启） |
| `security.toolSandboxing` | `false` | 工具级沙箱隔离（需重启） |
| `security.disableYoloMode` | `false` | **禁用 `bypass_permissions`（YOLO）**（需重启） |
| `security.blockGitExtensions` | `false` | 阻止从 Git 安装 / 加载扩展（需重启） |
| `security.environmentVariableRedaction.enabled` | `false` | 对可能含密钥的环境变量脱敏（需重启） |
| `security.crossSessionInbound` | 按权限模式回退 | 跨会话消息收件策略，见 [[cli-parallel-execution]] |

`security.disableYoloMode` 是团队层面**唯一能硬性禁掉 YOLO** 的开关，适合写进项目级配置。

### mcp / privacy / advanced / statusLine

| 配置项 | 默认 | 说明 |
| --- | --- | --- |
| `mcp.allowed` / `mcp.excluded` | — | MCP 服务器允许 / 排除列表（需重启） |
| `privacy.usageStatisticsEnabled` | `true` | 共享使用数据；**关闭即进入隐私模式** |
| `aiCodeStatistics.enabled` | `true` | 记录并上报 AI 生成代码统计（需重启） |
| `advanced.autoConfigureMemory` | `true` | 自动配置 Node.js 内存上限（需重启） |
| `advanced.dnsResolutionOrder` | — | DNS 解析顺序（需重启） |
| `advanced.excludedEnvVars` | `['DEBUG','DEBUG_MODE']` | 从项目上下文排除的环境变量 |
| `agents.overrides` | `{}` | 按 Agent 名覆盖其配置（启用状态/工具/模型/运行上限），需重启 |
| `statusLine.type` | `command` | 状态栏类型，**目前仅支持 `command`** |
| `statusLine.command` | `""` | 生成状态栏的 Shell 命令，**经 stdin 接收会话数据 JSON** |
| `statusLine.padding` | `0` | 水平填充字符数 |
| `statusLine.colors` | `{}` | 内置默认状态栏各段落颜色（`model` / `branch` / `separator`） |

### Qoder 环境变量全表

| 变量 | 说明 |
| --- | --- |
| `QODER_PERSONAL_ACCESS_TOKEN` | 个人访问令牌（PAT），**设置后自动使用 PAT 认证** |
| `QODER_CONFIG_DIR` | 用户配置目录（默认 `~/.qoder`） |
| `QODER_MODEL` | 指定模型 |
| `QODER_WORKING_DIR` | 工作目录 |
| `QODER_SESSION_ID` / `QODER_SESSION_NAME` | 会话 ID / 名称 |
| `QODER_PERMISSION_MODE` | 权限模式 |
| `QODER_APPEND_SYSTEM_PROMPT` | 追加系统提示 |
| `QODER_MCP_LAZY` | 设 `1` 启用 MCP 懒加载 |
| `QODER_SANDBOX` / `_IMAGE` / `_IMAGE_DEFAULT` / `_PROXY_COMMAND` | 沙箱相关，见 [[cli-sandbox-network]] |
| `SANDBOX` | **由沙箱注入**，检测是否已在沙箱内以避免嵌套 |
| `QODER_ASR_URL` | 语音识别服务地址 |
| `QODER_SUBAGENT_MODEL` | 子 Agent 使用的模型 |
| `QODER_MEMORY` | 设 `1` 启用自动记忆（**仅交互式会话生效**） |
| `QODER_MEMORY_USER` | 设 `1` 同时启用用户级自动记忆，**仅在 `QODER_MEMORY` 已启用时生效** |
| `QODER_AGENT_TEAMS` | 设 `1` 启用 Agent Teams（Beta），见 [[cli-agent-team]] |
| `QODER_FEATURE_CROSS_SESSION` | 设 `1` 启用跨会话消息（Beta） |

网络代理类变量（`HTTP_PROXY` / `HTTPS_PROXY` / `NO_PROXY` / `NODE_EXTRA_CA_CERTS` / `SSL_CERT_FILE`）见 [[cli-sandbox-network]]。

### 编辑配置的两种方式

- **`/settings`** 打开设置面板，查看与调整常用项（推荐——能看到最终生效值）
- 手工编辑对应层级的 `settings.json`

未标"需重启"的项通常即时生效。

## 交叉引用

- [[cli-permission-model]] — 权限配置的 8 层优先级（比 settings 的 5 级更细）
- [[cli-sandbox-network]] — `tools.sandbox*` / `advanced.dnsResolutionOrder` / 网络变量详解
- [[cli-memory-system]] — `context.*` 如何影响 `AGENTS.md` 与规则的发现
- [[cli-output-styles]] — `outputStyle` 顶层键与 `general.outputStyle` 的兼容关系
- [[cli-parallel-execution]] — `security.crossSessionInbound` 的「只能收紧不能放松」
- [[cli-undo-restore]] — `general.fileCheckpointing.enabled`
- [[cli-plan-mode]] — `general.plan.*` 三个子项
- [[cli-session]] — `general.sessionRetention.*` 会话清理策略
- [[cli-troubleshooting]] — 配置不生效的排查顺序（信任 → 层级 → 重启）
- [[cli-reference-index]] — 配置项与环境变量表格化速查

## 来源

- raw/qodercli/config-scope.md [official-docs] 2026-08-15
- raw/qodercli/settings.md [official-docs] 2026-08-15
- raw/qodercli/settings-reference.md [official-docs] 2026-08-15
