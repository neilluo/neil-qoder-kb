# CLI Authentication & Security — 认证方式与安全扫描

> 两种认证路径（交互式 `/login` 与 `QODER_PERSONAL_ACCESS_TOKEN`，**PAT 优先级更高**）；安全侧则是 L1/L2/L3 三级本地扫描 + L4 CI 全库扫描，以及一组硬性安全开关。

## 概述

认证与安全在官方文档里是两页，但实际使用中总是一起遇到：CI 里既要配 PAT，又要跑 `security scan`；企业环境既要过代理，又要收紧 YOLO。

Qoder CLI 使用 **Qoder 自有认证体系**，两种方式：

| 方式 | 适合 |
| --- | --- |
| **交互式登录**（推荐） | 日常本地使用 |
| **环境变量 PAT** | CI/CD 流水线、无浏览器自动化环境 |

## 详细内容

### 交互式登录

```shell
qoder
/login          # 别名 /signin
```

两个选项：

- **Login with Qoder Platform (Browser)**——打开浏览器完成验证
- **Use Qoder Personal Access Token**——用在 Qoder 设置中生成的 token 设置 `QODER_PERSONAL_ACCESS_TOKEN`

**浏览器登录后 Qoder CLI 会在后台自动刷新令牌**，日常无需手动重新登录。

### 无图形界面环境

无图形界面时 CLI **自动跳过拉起浏览器**，直接打印登录 URL 供手工复制。判定条件（任一满足）：

1. 设置了 `CI`
2. `BROWSER=www-browser`
3. `DEBIAN_FRONTEND=noninteractive`
4. 处于 SSH 会话（`SSH_CONNECTION`）
5. Linux 下未设置 `DISPLAY`、`WAYLAND_DISPLAY`、`MIR_SOCKET`

**所以远程服务器、容器、CI 环境无需额外配置**。浏览器打开失败时也能用同样的手工 URL 方式兜底。同一套判定见 [[cli-sandbox-network]]。

### Personal Access Token

创建与管理页面：`https://qoder.com/account/integrations`

```shell
# Linux / macOS
export QODER_PERSONAL_ACCESS_TOKEN="your_token_here"
```

```shell
# Windows CMD —— 注意不要加引号，CMD 会把引号存进变量值
set QODER_PERSONAL_ACCESS_TOKEN=your_token_here
```

```shell
# Windows PowerShell
$env:QODER_PERSONAL_ACCESS_TOKEN="your_token_here"
```

**Windows CMD 那条是高频踩坑点**：加了引号后令牌值里真的会带引号，表现为"令牌明明对的但认证失败"。

### PAT 优先级（关键）

**同时存在环境变量 PAT 与 `/login` 凭据时，认证优先使用环境变量中的 PAT。**

两个直接后果：

1. 想改用 `/login` 保存的凭据，**必须先清除该环境变量**
2. `/logout` 之前也必须先清除环境变量，**否则下次启动会再次用该令牌自动登录**——这会让"我已经登出了"变成假象

### 认证相关环境变量

| 变量 | 说明 |
| --- | --- |
| `QODER_PERSONAL_ACCESS_TOKEN` | PAT，设置后自动使用 |
| `QODER_CONFIG_DIR` | 自定义配置目录，默认 `~/.qoder` |

### 查看认证状态

```shell
/status
```

两个标签页：

- **Usage**——当前会话的 API 配额与 token 用量（套餐、额度、会话时长、代码改动量）
- **Status**——当前 CLI 状态信息

**怀疑认证有问题时这是最直接的排查入口**，详见 [[cli-insights-usage]]。

### 退出登录

```shell
/logout         # 别名 /signout，退出时会要求确认
```

### 认证常见问题

| 症状 | 处理 |
| --- | --- |
| 浏览器没自动打开 | 无图形界面下属正常，手工复制打印的 URL |
| 登录回调失败 / 长时间无响应 | 确认能访问 Qoder 服务，检查代理，见 [[cli-sandbox-network]] |
| PAT 无效或过期 | 到账号集成页重新生成并更新环境变量 |
| 登出后又自动登录了 | 环境变量 PAT 未清除 |

### 安全扫描：四个级别

| 级别 | 触发 | 是否消耗 Credits |
| --- | --- | --- |
| **L1 静态检查** | 本地自动 | **免费** |
| **L2 轻量扫描** | 本地自动 | 消耗 |
| **L3 深度扫描** | 本地自动 | 消耗 |
| **L4 CI 全库扫描** | 显式命令 | 消耗 |

三个本地开关，**默认全部 `true`**：

```json
{
  "securityScan": {
    "l1StaticCheck": true,
    "l2LightweightScan": true,
    "l3DeepScan": true
  }
}
```

**只有 L1 免费**——L2/L3 消耗 Credits，这是"额度莫名下降"的一个来源，可用 `/usage` 核对。

### `/security-settings` 面板

在交互中调整扫描级别，取值 `on` / `off` / `default` / `saved`。

> **只写用户级配置**——无法通过它设置项目级策略。团队统一策略要手工写项目级 `settings.json`，见 [[cli-config-scope]]。

> `/security-settings` 只出现在 `security.md`，**未收录进官方 `slash-reference.md`** [disputed]，见 [[cli-command-system]]。

### `/security-scan` 与 L4 CI 扫描

交互中用 `/security-scan`（支持三种工作流）。CI 中用 L4：

```bash
qoder --cwd <repo> security scan --all
```

| 选项 | 默认 | 说明 |
| --- | --- | --- |
| `--all` | — | 全库扫描。**与路径参数互斥** |
| `--report <format[=path]>` | — | 报告格式与输出路径 |
| `--fail-on <severity>` | `high` | 达到该严重级别即失败退出 |
| `--wait-timeout <seconds>` | `3600` | 等待超时 |
| `--config <path>` | — | 指定配置 |

**CI 全库扫描不受本地 1 万行的限制**——这是 L4 相对 L1~L3 最实质的差别，也是必须在 CI 里跑一次全量的理由。

`--fail-on high` 默认值意味着 medium/low 问题不会挡住流水线；要更严格就显式降低阈值。CI 集成见 [[cli-qoder-action]] 与 [[cli-scripting]]。

### 硬性安全开关

| 配置项 | 默认 | 作用 |
| --- | --- | --- |
| `security.disableYoloMode` | `false` | **禁用 `bypass_permissions`（YOLO）** |
| `security.folderTrust.enabled` | `true` | 文件夹信任（决定项目级配置是否加载） |
| `security.blockGitExtensions` | `false` | 阻止从 Git 安装 / 加载扩展 |
| `security.allowedExtensions` | — | 扩展白名单 |
| `security.environmentVariableRedaction.enabled` | `false` | 对可能含密钥的环境变量脱敏 |
| `security.toolSandboxing` | `false` | 工具级沙箱 |
| `security.crossSessionInbound` | 按权限模式回退 | 跨会话消息收件策略 |

全部**需重启**。

想在团队层面硬性禁掉 YOLO，`security.disableYoloMode` 写进**项目级** `settings.json` 是唯一可靠手段——它不像权限规则那样能被本地级放宽。见 [[cli-permission-model]]。

`security.environmentVariableRedaction.enabled` 默认关闭，值得注意：Hook 与 statusLine 命令会接触环境变量，把密钥暴露给它们的风险是真实的。见 [[cli-hook-system]]。

## 交叉引用

- [[cli-sandbox-network]] — 无图形界面判定的同一套条件；代理与证书导致的登录失败
- [[cli-config-scope]] — `security.*` / `securityScan.*` 配置该写在哪一层
- [[cli-permission-model]] — `disableYoloMode` 与权限模式的关系
- [[cli-insights-usage]] — `/status` 与 `/usage` 面板；L2/L3 的 Credits 消耗核对
- [[cli-qoder-action]] — CI 中如何配置 PAT 与安全扫描
- [[cli-scripting]] — 非交互式环境的认证与退出码
- [[cli-knowledge-repo-wiki]] — `qoder wiki` 的认证前提
- [[cli-hook-system]] — 环境变量脱敏与 Hook 的关系
- [[cli-command-system]] — `/login` `/logout` `/status` 及别名；`/security-settings` 的清单差异
- [[cli-troubleshooting]] — 认证失败的完整排查步骤

## 来源

- raw/qodercli/authentication.md [official-docs] 2026-08-15
- raw/qodercli/security.md [official-docs] 2026-08-15
- raw/qodercli/settings-reference.md [official-docs] 2026-08-15
- raw/qodercli/troubleshoot-auth.md [official-docs] 2026-08-15
