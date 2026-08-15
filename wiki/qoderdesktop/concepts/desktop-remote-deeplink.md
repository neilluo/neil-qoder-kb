# 远程控制与 DeepLink

> 两条"从外部驱动 Desktop"的通道：移动端远程控制（同账号 + 两个开关）与 DeepLink URL 协议（`qoder://` 五条 path，可外部唤起会话、加规则、装 MCP）。

## 概述

Desktop 不只能从自身界面驱动。远程控制让你用手机指挥桌面上的 Agent 干活；DeepLink 让任何能打开 URL 的地方（文档、内网页面、脚本、CI 通知）变成 Qoder 的入口 —— 一条链接就能拉起一个带预填提示词的 Quest，或给同事一键装好 MCP 服务。

## 详细内容

### 移动端远程控制（三步）

1. **安装移动端并用同一账号登录**；
2. Desktop **设置 → 移动端**，打开 **「允许 Qoder 移动端控制当前设备」**；
3. 打开 **「保持电脑处于唤醒状态」** —— 否则电脑休眠后远程任务会中断。

移动端侧的能力与云任务见 [[mob-remote-control]] 与 [[mob-cloud-tasks]]。

### DeepLink URL 格式

```
{scheme}://{host}/{path}?{params}
```

| 组成 | 值 |
|------|-----|
| scheme | `qoder` |
| host | `aicoding.aicoding-deeplink` |

**URL 总长上限 8,000 字符** —— 长提示词或大 MCP 配置容易超限。

### 五条 path

| Path | 作用 | 需要登录 |
|------|------|---------|
| `/chat` | 打开会话并预填提示词 | **是** |
| `/quest` | 创建 Quest 任务 | **是** |
| `/rule` | 添加规则 | 否 |
| `/command` | 添加自定义命令 | 否 |
| `/mcp/add` | 添加 MCP 服务 | 否 |

### 各 path 的参数

**`/chat`**

| 参数 | 必填 | 说明 |
|------|------|------|
| `text` | **是** | 预填的提示词 |
| `mode` | 否 | `agent` / `ask` / `chat` / `experts`；**`ask` 会按 `chat` 处理** |
| `isNewChat` | 否 | **默认 `true`**（开新会话） |

**`/quest`**

| 参数 | 必填 | 说明 |
|------|------|------|
| `text` | — | 任务描述 |
| `agentClass` | 否 | `LocalAgent`（**默认**）/ `LocalWorktree`（隔离到工作树，见 [[desktop-execution-env]]） |

**`/rule`**：`name` + `text`（见 [[desktop-rules]]）

**`/command`**：`name` / `text` / `description` / `scope`（`user` 或 `project`）

**`/mcp/add`**：`name` + `config`，其中 `config` 必须是 **base64 编码**的 JSON，且**必须包含 `command` 或 `url`**（见 [[desktop-mcp]]）。

### `/mcp/add` 的 config 编码（5 步，顺序不能错）

1. 写 MCP 配置对象；
2. `JSON.stringify(config)`；
3. `encodeURIComponent(...)`（处理非 ASCII）；
4. `btoa(...)` 做 base64；
5. 再 `encodeURIComponent(...)` 使其可安全放进 URL。

漏掉第 3 步会导致含中文的配置在 `btoa` 阶段直接抛错；漏掉第 5 步会因 base64 中的 `+` `/` `=` 被 URL 解析破坏，报 `Invalid Base64 encoded config`。

### 安全约束（官方明示 4 条）

1. DeepLink 可从外部触发，**不要把凭据明文写进 URL**（`env` 里的 token 会随链接扩散）；
2. 打开来源不明的 `qoder://` 链接等于让别人替你配置 Agent —— 加 Rule、装 MCP 都不需要登录；
3. `/chat`、`/quest` 需登录，未登录会提示；
4. 分享链接前确认 `text` 中不含内部信息。

### 排障表

| 提示 | 原因与处置 |
|------|-----------|
| `Unregistered deeplink path` | 版本过低，**需 ≥ 0.2.21**；升级 Desktop |
| `Missing required parameter` | 缺必填参数（如 `/chat` 少了 `text`） |
| `Invalid JSON config` | `/mcp/add` 的 config 解码后不是合法 JSON，或缺 `command`/`url` |
| `Quest Mode is disabled` | 目标环境未启用 Quest 模式 |
| 提示需要登录 | `/chat` `/quest` 必须已登录 |
| `Invalid Base64 encoded config` | 编码 5 步没走完（常见于漏掉最后一次 URL 编码） |

### 典型用法

- 内部文档里放"一键复现这个 bug"的 `/quest` 链接，`agentClass=LocalWorktree` 保证不污染同事工作区。
- 团队规范页放 `/rule` 链接，新人一键装上项目规则。
- 工具接入文档放 `/mcp/add` 链接，省掉手抄 JSON。

### Desktop 与 CLI 的差异边界

DeepLink 是**桌面应用的 URL scheme 注册**，只有 Desktop 能响应；CLI 靠命令行参数与配置文件达成等价效果。远程控制同理，依赖桌面常驻进程 —— CLI 侧的远程/云端形态见 [[cli-cloud-remote]]。

## 交叉引用

- [[mob-remote-control]] — 移动端侧的控制能力与限制
- [[mob-cloud-tasks]] — 移动端云任务，与远程控制本机的区别
- [[desktop-mcp]] — `/mcp/add` 目标能力与配置结构
- [[desktop-rules]] — `/rule` 写入的规则体系
- [[desktop-execution-env]] — `agentClass=LocalWorktree` 的隔离含义
- [[desktop-quest]] — `/quest` 创建的任务宿主
- [[desktop-troubleshooting]] — 更完整的启动、网络、登录排障
- [[cli-cloud-remote]] — CLI 侧远程能力对照

## 来源

- raw/qoderdesktop/user-guide/deeplink.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/remote-control.md [official-docs] 2026-08-15
