# Qoder 全家桶近期演进总览

> 汇总 6 个产品最近的重要变更，快速回答「Qoder 全家桶最近有什么新东西」以及「排障时应优先排查哪些破坏性变更」。

## 概述

本页基于 2026 年 5 月至 8 月的 release notes，提炼 Qoder IDE、Qoder CLI、Cloud Agents、QoderWork、QoderWake、JetBrains 插件六个产品线的最新版本、核心新能力与破坏性变更清单。

## 详细内容

### 各产品当前最新版本

| 产品 | 最新版本 | 发布日期 |
|------|----------|----------|
| Qoder IDE / Desktop | 1.24.1 | 2026-08-12 |
| Qoder CLI | 1.1.22 | 2026-08-14 |
| Cloud Agents | V0.7.0 | 2026-08-06 |
| QoderWork | 0.9.12 | 2026-07-15 |
| QoderWake | 0.2.6 | 2026-08-13 |
| JetBrains 插件 | 2026.806.58779059 | 2026-08-09 |

### 最近 30 天核心新能力

| 产品 | 版本 | 关键新能力 |
|------|------|------------|
| Qoder IDE | 1.24.1 | 应用名改为 Qoder IDE；Quest Live Voice 绑定工作区；声纹识别；侧边任务；HTTP Hooks；Deeplink 一键安装插件 |
| Qoder CLI | 1.1.22 | 跨会话消息；定时任务预算；自动主题；Agent Teams；`/subtask`；`/crontab` 看板；`/loop` 升级 |
| Cloud Agents | V0.7.0 | Agent Browser Use；Batch API；自然语言创建 Skill；GitHub 仓库挂载 |
| QoderWake | 0.2.6 | 群聊答疑专员 GA；连接器市场；控制台对话体验升级；工具权限审批更灵活；配置即时生效 |
| JetBrains 插件 | 2026.806.58779059 | DBML 语法高亮；D2/Vega-Lite/Graphviz/QRCode 图表渲染；终端 Full Access 模式 |
| QoderWork | 0.9.12 | 近期以稳定性修复为主；上次大版本 0.6.7 带来语音声纹识别、docx/pptx 技能升级、知识库 ZIP 上传 |

### 破坏性变更清单（排障优先排查）

| 产品 | 版本/日期 | 变更 | 影响 |
|------|-----------|------|------|
| Qoder IDE | 1.25.0 预告（2026-08-18 生效） | 安装目录与主程序名称调整：macOS 改为 `Qoder IDE.app/Contents/MacOS/Qoder`；Windows 目录/主程序改为 `Qoder IDE`；Linux 包名改为 `qoder-ide` | 企业白名单、自动化部署、分发管控需同步路径配置 |
| Qoder IDE | 1.24.1 | 应用展示名称正式更新为 Qoder IDE | 不影响功能与数据，但文档/脚本中的名称需对齐 |
| Qoder CLI | 1.1.11 | 移除 `/goal take` 命令；Goal 模式不再全局唯一，改为每个 session 独立 | 多会话脚本中依赖全局 Goal 的逻辑需调整 |
| Qoder CLI | 1.0.14 | Plan 模式从权限循环中独立：使用 `/plan` 切换，Shift+Tab 仅在权限模式间循环 | 快捷键与模式切换习惯需适应 |
| Qoder CLI | 0.2.13 | Worktree 隔离功能默认启用 | 子代理文件系统行为变化 |
| Cloud Agents | V0.6.0 | Schedule 每次运行使用独立会话，不再开放嵌套管理 Schedule | 定时任务状态管理与结果回写方式变化 |
| JetBrains 插件 | 2026.709.1 | 最低支持 JetBrains IDE 版本从 2020.3 提升至 2021.2 | 旧版 IDE 用户无法升级插件 |

### 跨产品共同趋势

- **语音与实时交互**：Qoder IDE 的 Qoder Voice / Quest Live Voice、QoderWork 的语音声纹识别、Qoder CLI 的语音流式输入均在近期密集迭代。
- **多智能体协作**：Qoder IDE 的专家团与侧边任务、Qoder CLI 的 Agent Teams、Cloud Agents 的多 Agent 协作、QoderWake 的群组团队协作，均体现向多 Agent 并行演进。
- **记忆与自进化**：Qoder IDE 的团队共享知识引擎、QoderWake 的记忆成长时间线与 Skill 自进化、Cloud Agents 的 Memory Store Agent 读写，形成跨产品记忆体系。
- **企业管控**：Qoder IDE 企业级 MCP 统一管控、QoderWork IM 渠道接入管控、Cloud Agents Forward Mode 与权限策略，均强化企业级治理能力。
- **Hook 与扩展**：Qoder IDE HTTP Hooks、Qoder CLI `/hooks` 与 asyncRewake、JetBrains 插件 Hook 机制，扩展点进一步统一。

## 交叉引用

- [[rn-desktop]] — IDE 完整版本时间线
- [[rn-qoder-cli]] — CLI 完整版本时间线
- [[rn-cloud-agents]] — Cloud Agents 完整版本时间线
- [[rn-qoderwork]] — QoderWork 完整版本时间线
- [[rn-qoderwake]] — QoderWake 完整版本时间线
- [[rn-jetbrains-plugin]] — JetBrains 插件完整版本时间线
- [[product-family-overview]] — 产品家族定位对比

## 来源

- raw/release-notes/desktop.md [official-docs] 2026-08-15
- raw/release-notes/qoder-cli.md [official-docs] 2026-08-15
- raw/release-notes/cloud-agents.md [official-docs] 2026-08-15
- raw/release-notes/qoderwork.md [official-docs] 2026-08-15
- raw/release-notes/qoderwake.md [official-docs] 2026-08-15
- raw/release-notes/jetbrains-plugin.md [official-docs] 2026-08-15
