# Qoder CLI 排障手册

> Qoder CLI 全部官方排障场景的单页索引：按症状分为安装、认证、配置、扩展、加载、网络、性能、常见错误八节，每节给出定位顺序、要检查的配置项与可执行命令。

## 概述

官方文档把排障拆成 8 个页面（`troubleshoot-install` / `-auth` / `-config` / `-extensions` / `-loading` / `-network` / `-performance` / `-faq`）。本页合并成一份按症状查的手册，目的是让"命令不存在""配置不生效""Hook 没触发"这类问题一次定位到具体检查项。

三条贯穿全部场景的通用前置检查：

1. **是否需要重启**——`settings.json` 的绝大多数改动（含 `security.*`、`mcp.*`、`ui.*`）在启动时读取，改完必须重启 `qoder`。
2. **目录是否受信任**——项目级配置、项目级 MCP、项目级插件在目录未受信任时**全部静默不加载**，不报错。
3. **`--debug` / `-d`**——附加调试输出，能直接看到配置加载、MCP 连接、Hook 触发的日志。

> 命令名是 `qoder`。`qodercli` 只是 npm 包名（`@qoder-ai/qodercli`）。见 [[cli-glossary]]。

## 详细内容

### 一、安装与升级

| 症状 | 定位顺序 |
| --- | --- |
| `qoder: command not found` | ① `npm config get prefix` 取 npm 全局前缀；② 确认 `<prefix>/bin` 在 `PATH` 中；③ `which qoder`（Windows：`where qoder` / `Get-Command qoder`）；④ 重开终端或 `source` shell 配置 |
| 安装报 `permission denied` / `EACCES` | 不要用 `sudo npm i -g`；改用 nvm/volta 等用户级 Node 管理器，或把 npm prefix 指到用户目录 |
| Windows on arm64 安装失败 | 官方**不支持** Windows arm64 原生安装 |
| `qoder update` 后版本没变 | 存在多渠道安装（安装脚本 + npm 全局）冲突。`which -a qoder` 列出全部命中路径，卸载多余的那份 |
| 想确认当前版本 | `qoder --version`（或 `-v`）；`/status` 也会显示版本 |

相关配置：`general.enableAutoUpdate` 控制自动更新；`QODER_CONFIG_DIR` 改变配置目录位置。安装细节见 [[cli-quickstart]]。

### 二、认证与账号

| 症状 | 定位顺序 |
| --- | --- |
| 启动即提示未认证 | `/login` 交互登录，或设置 `QODER_PERSONAL_ACCESS_TOKEN`（PAT） |
| 设了 PAT 仍失败 | 检查 PAT 是否过期/被吊销；`/status` 查看账号与 API 连通性 |
| `/logout` 后仍是登录态 | **PAT 优先级高于 `/login` 凭据**。必须清除 `QODER_PERSONAL_ACCESS_TOKEN` 环境变量才算真正登出 |
| 无图形界面环境无法完成 OAuth | 改用 PAT。判定为无图形界面时 CLI 会走设备码/PAT 路径 |
| Windows CMD 里 PAT 不生效 | CMD 用 `set QODER_PERSONAL_ACCESS_TOKEN=xxx`，**不要加引号**（引号会成为 token 的一部分）；PowerShell 用 `$env:...="xxx"`；bash/zsh 用 `export ...=xxx` |

完整认证机制见 [[cli-authentication]]。

### 三、配置不生效

按这个顺序排查：

1. **重启了吗**——大多数配置项启动时读取。
2. **被更高优先级覆盖了吗**——5 级优先级（后者覆盖前者）：
   `内置默认` → `用户级 ~/.qoder/settings.json` → `项目级 <project>/.qoder/settings.json` → `本地级 <project>/.qoder/settings.local.json` → `--settings <path>` 命令行指定（**最高**）。
3. **项目级配置被忽略**——目录未受信任。检查 `security.folderTrust.enabled`，启动时的信任提示要选"信任"，或把路径写进 `permissions.trustDirectories`。
   > `/add-dir` 只是**追加可访问目录**，不能把一个未受信任的目录变成受信任目录。
4. **JSON 格式错误**——Qoder 的 settings JSON **允许 `//` 与 `/* */` 注释**，BOM 会被忽略；但尾随逗号等真正的语法错误会导致整个文件被跳过。
5. **深度合并语义**——对象按 key 深度合并，数组整体替换。

配置层级与全量配置项见 [[cli-config-scope]]。

### 四、扩展：Hooks / MCP / 插件

**任何扩展不生效，先查这两项**：目录是否受信任 + 是否做了热重载。

热重载命令：`/mcp reload`（别名 `/mcp refresh`）、`/plugins reload`、`/skills reload`、`/agents reload`。

#### Hooks 没触发

| 检查项 | 说明 |
| --- | --- |
| 事件名拼写 | 必须是官方事件名，大小写敏感，见 [[cli-hook-system]] |
| `matcher` | 只对支持 matcher 的事件生效；工具名要匹配得上 |
| 脚本可执行权限 | `chmod +x`；Windows `.bat` 需要 `cmd.exe /c` 包一层 |
| 退出码语义 | `0` 成功（stdout 可回 JSON）；`2` 阻塞并把 stderr 作为反馈；**其他退出码是非阻塞错误** |
| stdin 未按预期解析 | Hook 从 stdin 读 JSON，不是从 argv |
| stdout JSON 报 `hookSpecificOutput is missing required field "hookEventName"` | `hookSpecificOutput` 里**必须**带 `hookEventName` |
| 面板确认 | `/hooks` 查看已加载的 Hook |

#### MCP 服务器连不上

- `/mcp` 看连接状态与错误。
- stdio 类型确认 `command` / `args` / `cwd` 正确、命令在 PATH 中。
- **项目级 MCP 默认需逐个批准**：`mcp.enableAllProjectMcpServers: true` 全部批准，或 `mcp.enabledProjectMcpServers: ["name"]` 白名单。
- HTTP/SSE 类型检查 `headers` 认证信息与 `timeout`（毫秒）。
- 启动慢/首轮 token 高 → 开懒加载 `mcp.lazyLoad: true` 或 `QODER_MCP_LAZY=1`。
- 排查隔离：`--strict-mcp-config` 只加载 `--mcp-config` 指定的服务器；`--allowed-mcp-server-names` 限定名单。

#### 插件没加载

- `/plugins` 看已安装/启用状态；`qoder plugins validate <path>` 校验目录。
- manifest 在 `.qoder-plugin/plugin.json`（**不在插件根目录**），可省略；`name` 必须 kebab-case 且不含空格。
- 约定目录：`commands/` `agents/` `skills/` `hooks/hooks.json` `output-styles/` `workflows/` `bin/` `.mcp.json`。
- 被安全策略拦截：`security.blockGitExtensions: true` 会阻止从 Git 安装/加载；`security.allowedExtensions` 非空时只允许匹配正则的来源（**覆盖 `blockGitExtensions`**）。

详见 [[cli-tool-mcp]]、[[cli-plugin]]。

### 五、记忆 / Skills / Subagent 没加载

#### 记忆文件

| 配置项 | 默认值 | 作用 |
| --- | --- | --- |
| `context.fileName` | `AGENTS.md` | 上下文文件名。改过就不再找 `AGENTS.md` |
| `context.memoryBoundaryMarkers` | `.git` | 向上查找的边界标记，遇到即停止上溯 |
| `context.loadMemoryFromIncludeDirectories` | — | 是否从 `--add-dir` 追加的目录加载记忆 |
| `context.discoveryMaxDirs` | `200` | 目录扫描上限，超大仓库可能扫不到深层文件 |

`/memory` 查看实际加载了哪些文件。`@` 导入没生效时确认路径相对当前文件、目标文件存在。

#### Skills

- 路径必须是 `skills/<name>/SKILL.md`。
- `SKILL.md` frontmatter：`name` 必填（仅小写字母/数字/连字符，≤64 字符）、`description` 必填（≤1024 字符，模型据此判断何时调用）。
- 来源优先级（后者覆盖前者）：**内置 < 插件 < 项目 < 用户**。同名时高优先级胜出。
- 条件 Skill 在条件不满足时不出现在列表里。
- `/skills` 查看；`/skills reload` 重载。管理员权限受限时 `/skills` 不可用。

#### Subagent

- `agents.overrides` 可禁用或改写内置 Subagent 的模型与工具集。
- `--agents <path>` 只对**本次会话**生效。
- `/agents` 查看清单。

见 [[cli-memory-system]]、[[cli-skill]]、[[cli-subagent]]。

### 六、网络、代理与证书

| 症状 | 处理 |
| --- | --- |
| 请求超时 / `fetch failed` | 开 `general.retryFetchErrors`；`--max-model-request-retries` 提高重试次数 |
| 企业代理后无法连接 | 设 `HTTP_PROXY` / `HTTPS_PROXY` / `NO_PROXY` |
| DNS 解析异常（IPv6 环境） | `advanced.dnsResolutionOrder` 调整 IPv4/IPv6 顺序 |
| `unable to verify the first certificate` | 自签/企业 CA。设 `NODE_EXTRA_CA_CERTS=<ca.pem>` 或 `SSL_CERT_FILE` |
| TLS 握手失败但证书正常 | 检查**系统时间偏差**，时间不对会导致证书校验失败 |
| 中国区 VPC 接入 | 配置 `vpcInstanceName`（仅 CN 区可用） |
| 浏览器相关工具打不开页面 | 沙箱网络隔离可能拦截出网，见 [[cli-sandbox-network]] |

### 七、性能、上下文与长会话

| 方向 | 手段 |
| --- | --- |
| 上下文压力 | `/context` 看上下文构成 → `/compact` 压缩 → `/clear` 或 `/new` 重开；`model.maxSessionTurns` 限制单会话轮数 |
| 内存占用高 | `advanced.autoConfigureMemory` 自动调节；`ui.showMemoryUsage` 显示占用便于观察 |
| 终端渲染卡顿 | `ui.terminalBuffer`、`ui.renderProcess`、`ui.useAlternateBuffer` + `ui.incrementalRendering`、关掉 `ui.showSpinner` / `ui.loadingPhrases` |
| 文件搜索慢 | 开 `tools.useRipgrep` |
| Shell 命令卡住 | `tools.shell.inactivityTimeout`（默认 `300` 秒）无输出即超时 |
| 启动慢 | MCP 懒加载 `mcp.lazyLoad` / `QODER_MCP_LAZY=1`；减少启动即连接的 MCP 服务器 |

用量与成本观测见 [[cli-insights-usage]]。

### 八、常见错误与 FAQ

| 错误信息 | 原因与处理 |
| --- | --- |
| `fetch failed` | 网络/代理问题。开 `general.retryFetchErrors`，检查代理与证书 |
| 未认证 / `unauthorized` | `/login` 或设 PAT，见第二节 |
| `command not found` | PATH 问题，见第一节 |
| 权限被拒绝，操作没执行 | 当前权限模式或 `permissions.deny` 规则拦截。`/permissions` 查看规则，`Shift+Tab` 切换权限模式。**`dont_ask` 模式下任何原本要询问的动作都直接拒绝** |
| 配置改了没反应 | 见第三节（重启 / 优先级 / 目录信任 / JSON 格式） |

常问问题：

- **改了配置要不要重启？** 绝大多数要。
- **怎么知道当前生效的是哪份配置？** `/settings`（别名 `/config`）+ `--debug`。
- **怎么彻底不弹权限窗？** 交互场景 `auto`；headless 场景 `dont_ask`（拒绝而非放行）或 `bypass_permissions`/`--yolo`（全放行，仅限可信环境）。见 [[cli-permission-model]]。
- **怎么看到底跑了哪些工具？** `/tools` 看可用工具，`--debug` 看调用日志。
- **改坏了代码怎么回退？** `/rewind`（别名 `/checkpoint`、`/undo`），见 [[cli-undo-restore]]。
- **怎么排查是不是扩展导致的？** 用 `--setting-sources` / `--strict-mcp-config` 缩小加载范围做二分。
- **调试开关是什么？** `--debug` / `-d`。

## 交叉引用

- [[cli-config-scope]] — 配置层级、优先级与全量配置项，第三节的完整背景
- [[cli-hook-system]] — Hook 事件清单、Handler 字段与退出码语义
- [[cli-tool-mcp]] — MCP 传输方式与配置字段
- [[cli-plugin]] — 插件 manifest 与目录约定
- [[cli-permission-model]] — 权限模式与规则语法，权限被拒场景的依据
- [[cli-sandbox-network]] — 沙箱后端与网络隔离对出网行为的影响
- [[cli-authentication]] — 登录方式、PAT 优先级与安全扫描
- [[cli-memory-system]] — 记忆文件加载逻辑
- [[cli-skill]] — Skill 目录结构与来源优先级
- [[cli-reference-index]] — 各官方参考页的表格化速查入口
- [[cli-quickstart]] — 安装与首次运行

## 来源

- raw/qodercli/troubleshoot-install.md [official-docs] 2026-08-15
- raw/qodercli/troubleshoot-auth.md [official-docs] 2026-08-15
- raw/qodercli/troubleshoot-config.md [official-docs] 2026-08-15
- raw/qodercli/troubleshoot-extensions.md [official-docs] 2026-08-15
- raw/qodercli/troubleshoot-loading.md [official-docs] 2026-08-15
- raw/qodercli/troubleshoot-network.md [official-docs] 2026-08-15
- raw/qodercli/troubleshoot-performance.md [official-docs] 2026-08-15
- raw/qodercli/troubleshoot-faq.md [official-docs] 2026-08-15
- raw/qodercli/settings-reference.md [official-docs] 2026-08-15
- raw/qodercli/mcp-reference.md [official-docs] 2026-08-15
- raw/qodercli/plugins-reference.md [official-docs] 2026-08-15
