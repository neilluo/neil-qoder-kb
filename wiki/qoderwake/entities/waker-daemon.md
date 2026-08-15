# Daemon 守护进程

> QoderWake 的核心常驻服务进程，提供 Web 控制台（端口 19820）、进程生命周期管理、云端 Gateway 桥接，将 QoderCLI 从命令行工具升级为 7×24 在线的平台服务。

## 概述

Daemon 是 QoderWake 的主进程，启动后以守护进程模式常驻运行。它承载了 Web Server、Session Manager、Trigger Scheduler、Channel 等所有平台级服务，并通过 spawn 子进程调用 QoderCLI 执行实际任务。

**一句话定位**：如果 QoderCLI 是发动机，Daemon 就是把它装进车里的底盘。

## 官方文档校验（2026-08-15）

2026-08 新增的 `settings.md` 与大幅改写的 `installation.md` 证实了本页大部分逆向结论：

| 逆向结论 | 官方依据 | 结果 |
|----------|----------|------|
| 存在常驻守护进程 | `settings.md`：「系统登录时自动启动 QoderWake **后台进程**」 | 升 **[official-docs]** |
| `start` / `stop` / `restart` / `status` 生命周期命令 | `installation.md` 完整命令表，并新增 `--open` / `--force` / `portal` / `portal --no-open` / `update --check` / `update` / `restart --force` | 升 **[official-docs]** |
| Web 控制台默认 `http://127.0.0.1:19820`，仅本地访问 | `installation.md` 原文展示同一地址 | 升 **[official-docs]** |
| 云端 Gateway 桥接 + 本机设备注册（MachineBridge） | `settings.md` 网络诊断三项：「**Gateway 认证**」「**机器注册**」「Work 回程」 | 升 **[official-docs]**（具体 URL 仍为逆向） |
| `system.launchAtLogin` / `system.preventSleep` | `settings.md` 系统设置项「开机自动启动」「保持系统唤醒」 | 升 **[official-docs]**（行为；JSON 键名仍为逆向） |
| 远端员工/会话管理 API | `settings.md` 系统设置项「**允许远端配置管理** —— 允许从其他设备修改 Waker、技能和连接器配置」 | 能力升 **[official-docs]**，端点路径保持 [reverse-engineering] |
| `~/.qoderwake/` 为数据根目录 | `installation.md` FAQ：「必要时先使用 `~/.qoderwake/bin/qoderwake`」 | 升 **[official-docs]**（根目录；`run/` 子目录文件名仍为逆向） |
| Worker 注册表 / 内置 Cron / 上报间隔 / 并发上限 | 官方完全未提及 | 保持 **[reverse-engineering]** |

### 需要修正的一条：端口不是固定的

> ⚠️ 官方明确：`portal` 会读取**实际端口**，默认 `19820`，**端口被占用时会自动顺延**。因此不能假定控制台一定在 19820；`~/.qoderwake/run/daemon.port` 记录实际端口这一逆向发现与官方行为完全一致。 [official-docs]

### 官方披露的新信息（逆向未覆盖）

| 项 | 说明 |
|---|---|
| **网络诊断** | 设置 → 「网络诊断」→「开始诊断」，依次检查 **Gateway 认证 / 机器注册 / Work 回程**；失败项可展开看摘要和日志 |
| **环境与设备** | 一个账号可管多台设备，列表显示设备名称、在线状态、**版本**和 **Waker 数量**；可「添加设备」（选系统 → 复制安装命令），离线且非当前设备可移除 |
| **版本更新** | 设置页显示当前运行版本 + 「检查更新」；CLI 为 `update --check` → `update` → `restart`；装完但版本未变时用 `status` 核对运行版本 |
| **凭据存储边界** | 开启远端配置管理后，**认证凭据、Token 和密钥仍保留在本机**，文件与工具能力继续受项目及权限配置限制 |
| **登录失效降级** | 登录失效但只需继续本地模式时，执行 `qoderwake restart --force`；未登录仍可用本地模式，云端与远程能力需有效账号 |

以上均为 [official-docs] 2026-08-15。

> 「Work 回程」这一诊断项值得留意 —— 官方把它与 Gateway 认证、机器注册并列为必须通过项，提示 Daemon 与 QoderWork 侧存在回程链路，但官方未解释具体用途。**待澄清**。

## 详细内容

### 进程管理

#### 生命周期命令

```bash
qoderwake start --open   # 启动 Daemon 并打开控制台
qoderwake portal         # 服务已运行时打开 Web Console（读取实际端口）
qoderwake portal --no-open  # 只打印地址
qoderwake status         # 查看运行状态与版本
qoderwake restart --open # 重启并重新打开控制台
qoderwake restart --force # 登录失效但仅需本地模式
qoderwake stop           # 正常停止（登录状态保留）
qoderwake stop --force   # 强制停止（当前任务可能中断）
```

以上命令均为 [official-docs] 2026-08-15。

> ⚠️ 停止或重启前先确认是否有进行中的对话任务、自动任务或 WakerFlow，强制停止可能中断当前执行。 [official-docs]

#### 运行时文件

位于 `~/.qoderwake/run/`：

| 文件 | 说明 |
|------|------|
| daemon.pid | 进程 PID |
| daemon.port | 监听端口（默认 19820） |
| daemon.lock | 进程锁（防多实例） |
| daemon.info.json | 完整运行信息（PID/port/version/uid） |
| daemon.workers.json | 活跃 Worker 注册表 |

#### daemon.info.json 示例

```json
{
  "pid": 61599,
  "port": 19820,
  "version": "0.1.14",
  "uid": "unique-instance-id"
}
```

#### daemon.workers.json 结构

```json
{
  "schemaVersion": 2,
  "workers": {
    "<session-id>": {
      "sessionId": "...",
      "pid": 12345,
      "pgid": 12345,
      "agentId": "...",
      "buildRegion": "...",
      "status": "active"
    }
  }
}
```

**关键发现**：存在特殊 Worker `__workflow_customizer__`（工作流定制器专用 Agent），说明 Daemon 为特定系统任务保留了专用 Worker 槽位。

### Web 控制台

#### 地址

`http://127.0.0.1:19820`（默认，仅本地访问）

#### API 端点

| 路径 | 方法 | 说明 |
|------|------|------|
| /api/agents | GET | 数字员工列表 |
| /api/sessions/<id>/events | GET | 会话事件列表 |
| /api/sessions/<id>/events/stream | GET | SSE 实时事件流 |
| /api/sessions/<id>/artifacts | GET | 会话产物 |
| /api/employee-templates | GET | 员工模板列表 |
| /api/skill-market | GET | 技能市场 |
| /api/settings/language | GET | 语言设置 |
| /api/feedback/meta | GET | 反馈元数据 |
| /api/internal/permissions/check | POST | 内部权限检查 |

#### 云端桥接

Daemon 通过 MachineBridge 与远端 Gateway 建立双向连接：

```
Daemon → https://openapi.qoder.sh/api/v1/remote/machines/bridge（注册本机设备）
Cloud  → /api/v1/remote/employees（远端员工管理）
Cloud  → /api/v1/remote/sessions/query（远端会话查询）
```

### 配置

#### 核心配置（config.json）

| 参数 | 默认值 | 说明 |
|------|--------|------|
| webPort | 19820 | Web 服务端口 |
| webHost | 127.0.0.1 | 监听地址 |
| heartbeatInterval | 30000ms | 心跳间隔 |
| sseReconnectInterval | 5000ms | SSE 重连间隔 |
| sseMaxReconnectAttempts | 10 | SSE 最大重连次数 |
| sessionCheckInterval | 60000ms | 会话状态检查间隔 |

#### 系统设置（settings.json）

| 参数 | 说明 |
|------|------|
| system.launchAtLogin | 开机自启 |
| system.preventSleep | 运行时阻止休眠 |
| triggerQueue.maxGlobalActiveSessions | 全局最大并发（默认 20） |
| triggerQueue.maxActiveSessionsPerWorker | 单 Worker 最大并发（默认 5） |
| backup.preUpgrade.retentionCount | 升级前备份保留数（默认 5） |

#### 上报配置

| 类型 | 间隔 | 说明 |
|------|------|------|
| reporter.telemetry | 30s | 遥测数据上报 |
| reporter.taskSync | 10s | 任务状态同步 |
| reporter.logCollector | 60s | 日志收集上报 |

### 内置定时任务

Daemon 自带 5 个系统级 Cron 任务：

| 任务 | 调度 | 说明 |
|------|------|------|
| session-timeout-check | `* * * * *` | 每分钟检查会话超时 |
| system-health-check | `*/5 * * * *` | 每 5 分钟健康检查 |
| session-cleanup | `0 0 * * *` | 每天清理过期会话 |
| qoderwake-memory-daily-maintenance | `0 3 * * *` | 每天 03:00 记忆维护 |
| qoderwake-agent-profile-summary | `0 2 * * *` | 每天 02:00 Agent 画像总结 |

> 其中前两项得到了官方**行为层面**的侧面佐证：`memory.md` 写「系统可能**自动归纳记忆**」、新 Waker 需「先完成有效会话，**等待自动归纳**」，即确存在周期性的记忆归纳任务。具体任务名与 cron 表达式仍为逆向。 [official-docs]（自动归纳存在）/ [reverse-engineering]（调度细节）

### 技术栈

- **运行时**：Bun 1.3.14（非 Node.js）
- **前端**：Vite 构建的 Web UI
- **数据库**：SQLite（默认）/ PostgreSQL
- **二进制大小**：约 91 MB（Bun 单文件打包）
- **macOS 集成**：LaunchAgent `com.qoder.QoderWake`

## 交叉引用

- [[waker]] — Daemon 管理的数字员工实体
- [[waker-data-model]] — Daemon 使用的 70 张数据库表
- [[waker-hook-lifecycle]] — Daemon 注入 QoderCLI 的 Hook 链
- [[waker-trigger-plugins]] — Daemon 加载的触发器插件
- [[waker-plugin-system]] — Daemon 级与 Agent 级的双层插件
- [[session-lifecycle]] — Cloud Agents 的 Session 状态机（对比参考）

## 来源

- raw/qoderwake/installation.md [official-docs] 2026-08-15（完整 CLI 命令表、控制台地址与端口顺延、`~/.qoderwake/bin/`）
- raw/qoderwake/settings.md [official-docs] 2026-08-15（后台进程、开机自启、保持唤醒、远端配置管理、网络诊断三项、环境与设备、更新命令）
- raw/qoderwake/memory.md [official-docs] 2026-08-15（自动归纳记忆的存在）
- ~/.qoderwake/run/ 目录结构分析 [reverse-engineering] 2026-06-30
- ~/.qoderwake/config/ 配置文件分析 [reverse-engineering] 2026-06-30
- qoderwake status 命令输出 [verified-by-api] 2026-06-30
- **待澄清**：官方网络诊断中的「Work 回程」含义未解释；内置 Cron、Worker 注册表、并发上限仍无官方对应描述
