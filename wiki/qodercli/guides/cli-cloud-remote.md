# CLI Cloud & Remote — 云端执行、远程控制与 IDE 集成

> 三种突破本地终端的方式，**产物落地位置完全不同**：Cloud Mode 全在云端 VM（读不到本地未保存的修改）、Remote Control 产物全在本地电脑、ACP 由 IDE 侧提供文件与终端能力。

## 概述

三者解决的是三个不同问题：

| 方式 | 解决的问题 | 任务执行位置 | 产物位置 | 本地是否需保持活跃 |
| --- | --- | --- | --- | --- |
| **Cloud Mode**（`--remote`） | 本地不便长时间占用 | 云端 VM | 云端 | **不需要** |
| **Remote Control** | 人离开了电脑但任务要继续可控 | 本地电脑 | 本地 | **需要** |
| **ACP** | 想在编辑器里用 CLI 的能力 | 本地电脑 | IDE 侧提供 | 需要 |

**「本地是否需保持活跃」是选型的第一分岔口**：只有 Cloud Mode 能真正关机走人。

## 详细内容

### Cloud Mode：`--remote`

```bash
qoder --remote "review the auth middleware in src/middleware and suggest improvements"
```

执行链路四步：

1. 在选定的远程环境中创建一个新的**云端会话（Cloud Session）**
2. 把任务描述发送到云端 Agent
3. **实时流式打印**云端 Agent 的输出（思考、工具调用、最终结果）到本地终端
4. 完成后打印会话 URL，可在 Web 端继续追溯

```plaintext
Cloud remote session created.
Session ID: qs_01krxhzz******351vhya
Environment: Default (env_01kqs75n******6x6hmj53ds)
URL: https://qoder.com/agents/session/qs_01krxhzz******351vhya
```

**任务发起后即使关闭本地终端，云端 Agent 仍继续执行**；下次打开 CLI 或访问 Web 控制台即可恢复进度。

命令语义表：

| 项目 | 说明 |
| --- | --- |
| 上下文 | **不依赖本地工作目录**，所有读写发生在云端环境中 |
| 中断行为 | 本地 `Ctrl+C` **仅断开终端订阅**，云端任务继续执行 |
| 需要登录 | 是（首次使用触发 `qoder login`） |
| 需要 GitHub 授权 | 是——需在 Qoder 官网 > 服务集成 > GitHub 集成中授权对应仓库 |

> **报 `Cannot find package` 错误时**：改用 Cloud Agents 的 HTTP API 通过 curl 直接调用，见 [[quickstart]]。

适用场景：长时任务（训练、批量重构、大规模审查）/ 离线发起（飞机、地铁上写 prompt，回来看结果）/ 统一环境（避免「在我电脑上能跑」）/ 资源隔离（独立 CPU、内存、网络配额）。

### 选择云端环境：`/remote-env`

在交互式会话中输入 `/remote-env`，CLI 弹出环境选择器：

```plaintext
Remote Environment

Select the default cloud environment.

❯ 1. Default
  2. Sessions: test · Network: trusted
```

选定后写入**用户级**配置：

```json
{
  "remote": {
    "defaultCloudEnvironmentId": "env_01kq********hmj53ds"
  }
}
```

| 项目 | 说明 |
| --- | --- |
| 触发位置 | **仅交互式会话可用**（输入 `/` 后选择） |
| 作用 | 选择 / 切换 / 创建云端执行环境，作为 `--remote` 的默认值 |
| 影响范围 | 用户级（`~/.qoder/settings.json`），**多终端共享** |

之后所有 `--remote` 调用复用该默认环境。环境本身的概念（Sessions、Network 信任级别）属于 Cloud Agents 侧，见 [[environment]]。

### Cloud Mode 的两个明确边界

| 问题 | 答案 |
| --- | --- |
| 本地未保存的修改能在 `--remote` 中读取吗？ | **不能**。任务运行在云端独立 VM，访问的是当前环境对应的 **Remote GitHub 项目** |
| 能在一台电脑上同时跑多个 `--remote` 吗？ | **可以**。每个调用创建独立云端 Session，互不影响；任务列表在 Cloud Agents 控制台查看 |

第一条是最常见的误用：**`--remote` 不上传本地工作区**，未 push 的改动云端看不见。

### Remote Control 两种模式

| 模式 | 前提 | 启动方式 | 适用场景 |
| --- | --- | --- | --- |
| **远程控制模式** | **已有运行中的 CLI 会话** | 会话内 `/remote-control` | 已经在电脑上开工，临时要离开但想继续监控和操作 |
| **守护进程模式**（Daemon session） | **不需要先启动会话** | 项目目录直接 `qoder remote-control` | 电脑保持待命，随时用手机发起新任务 |

两者都**需要保持本地电脑处于活跃状态**，产物都保存在本地电脑上。

**远程控制模式**流程：

```bash
/remote-control          # 开启，显示二维码和 URL
/remote-control status   # 查看当前远程控制连接状态
/remote-control stop     # 停止
```

手机相机扫码或复制 URL 在浏览器打开即可连接。移动端需**使用相同账号登录**。连接后可以：实时查看本地 CLI 运行状态 / 对需要审批的操作进行交互 / 从移动端发送新任务。

**守护进程模式**流程：

```bash
qoder remote-control     # 项目目录中直接运行，显示二维码和 URL
# Ctrl+C 退出该模式
```

移动端右下角 `+` 新建任务。两个关键行为：**无需等待第一个任务完成即可发送第二个**；**移动端独立显示每个任务的状态和结果**；CLI 会**按顺序或并行**处理任务。

Web 端管理入口：`https://qoder.com/agents`。

移动端审批交互与本地权限模式的关系见 [[cli-permission-model]]——远程审批消费的是同一套 `ask` 结果。

### ACP：Agent Client Protocol

ACP 是**客户端与 Agent 之间的协议**，用于 CLI 与各种编辑器集成。Qoder CLI 实现了该协议标准，因此可被集成到任何实现了 ACP 的客户端中。

```bash
qoder --acp     # 以 ACP 服务器形式启动，客户端用标准输入输出通信
```

支持范围：

- 操作系统：macOS、Linux、Windows
- CPU 架构：arm64、amd64（**Windows arm64 暂不支持**）

**两种运行模式**：

| 模式 | 等价于 |
| --- | --- |
| 默认模式 | CLI 的默认启动模式，按默认权限设置运行 |
| **Bypass Permissions 模式** | CLI 的 `--yolo`，跳过权限检查自动执行工具 |

**ACP 内只支持 4 个斜杠命令**（功能与 CLI 中同名命令相同）：

| 命令 | 作用 |
| --- | --- |
| `/init` | 执行项目理解，生成 `AGENTS.md` 记忆文件 |
| `/memory` | 显示或刷新记忆信息 |
| `/about` | 显示版本信息 |
| `/help` | 显示可用 ACP 命令 |

这是 ACP 与 TUI 差距最大的地方——TUI 里的 `/agents` `/tools` `/goal` `/tasks` 等**在 ACP 中不可用**，见 [[cli-command-system]]。

**能力支持表**：

| 特性 | 支持 | 说明 |
| --- | --- | --- |
| 内置工具 | ✅ | 与 CLI 相同 |
| Subagent | ✅ | 与 CLI 相同 |
| MCP Server | ✅ | **Stdio、SSE、Streamable HTTP** 三种类型（未列 `ws`） |
| 权限配置 | ✅ | 与 CLI 相同 |
| 上下文压缩 | ✅ | 与 CLI 相同 |
| 多模态 | ✅ | 支持图像 |
| 文件操作 / Terminal | ✅ | **通过 ACP 协议使用 IDE 侧提供的能力** |

最后一行是 ACP 的架构特点：**文件读写和终端不由 CLI 自己做，而是委托给 IDE**。

### Zed IDE 集成配置

macOS / Linux：

```json
{
   "agent_servers": {
      "Qoder CLI": {
          "type": "custom",
          "command": "qoder",
          "args": ["--acp"]
      }
   }
}
```

Windows：

```json
{
   "agent_servers": {
      "Qoder CLI": {
          "type": "custom",
          "command": "~\\AppData\\Roaming\\npm\\qoder.cmd",
          "args": ["--acp"]
      }
   }
}
```

> **Zed 版本 0.215.2 及之前，`type` 不需要配置。**

配置文件路径：

| 平台 | 路径 |
| --- | --- |
| macOS / Linux | `~/.config/zed/settings.json` |
| Windows | `~\AppData\Roaming\Zed\settings.json` |

配置完成后创建 Thread 时即可选择 Qoder CLI。

### ACP 的登录方式

ACP 客户端**共用 Qoder CLI 的登录状态**。已登录过 CLI 则无需再次登录。

两种方式：

```bash
qoder login    # 启动浏览器登录流程，打印登录 URL，可用时自动打开浏览器
```

或用环境变量 `QODER_PERSONAL_ACCESS_TOKEN`——CLI 启动时会检测它完成身份验证，这是 IDE 集成场景的推荐做法：

```json
{
   "agent_servers": {
      "Qoder CLI": {
          "env": {
              "QODER_PERSONAL_ACCESS_TOKEN": "your_personal_access_token_here"
          },
          "command": "qoder",
          "args": ["--acp"]
      }
   }
}
```

Token 获取地址：`https://qoder.com/account/integrations`。认证细节见 [[cli-authentication]]。

## 交叉引用

- [[cli-session]] — TUI / Print / ACP 三种会话模式
- [[cli-authentication]] — `qoder login` 与 `QODER_PERSONAL_ACCESS_TOKEN`
- [[cli-permission-model]] — ACP 的 `requestPermission` 与移动端审批
- [[cli-command-system]] — ACP 仅支持 4 个斜杠命令的对比
- [[cli-tool-mcp]] — ACP 下的 MCP 传输类型差异
- [[cli-goal-system]] — 远程发起长周期目标
- [[cli-parallel-execution]] — 守护进程模式的多任务处理
- [[cli-config-scope]] — `remote.defaultCloudEnvironmentId` 的用户级作用域
- [[session]] — Cloud Agents 的 Session 概念
- [[environment]] — 云端环境的 Sessions 与 Network 配置
- [[quickstart]] — Cloud Agents HTTP API 的替代路径

## 来源

- raw/qodercli/cloud-mode.md [official-docs]
- raw/qodercli/remote-control.md [official-docs]
- raw/qodercli/acp.md [official-docs]
