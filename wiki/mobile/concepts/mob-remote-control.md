# 移动端远程控制机制

> 手机 App / H5 / 浏览器网页版用同账号「接管」你电脑上正在跑的 Qoder 任务：查看进度、审批关键操作、审核 Plan 方案。任务仍在本机执行，移动端只是控制面。

## 概述

远程控制解决的是一个具体的时间损耗：长任务跑到一半停在「等你确认」，而你不在电脑前。它把电脑上正在执行的任务延伸到手机 / 浏览器，让你只在**关键节点**介入，而不必守在终端前。

必须区分两条完全不同的链路：**远程控制 = 任务在你的电脑上跑**，而 [[mob-cloud-tasks]] 的云端任务 = 任务在 Qoder 云端环境跑，本机可关机。两者的任务会并列显示在同一个会话列表里，容易混淆。

## 详细内容

### 可被接管的对象

| 被控端 | 支持情况 | 对应文档实体 |
|---|---|---|
| **Qoder IDE / Desktop（Quest 任务）** | ✅ 需在 Desktop 设置中开启开关 | [[desktop-quest]] |
| **Qoder CLI** | ✅ 两种模式：会话内 `/remote-control` 或守护进程 `qodercli remote-control` | [[cli-cloud-remote]] |
| **JetBrains 插件** | ❌ 官方文档未提及 `[inferred]` | [[jb-vs-desktop]] |

### 连接建立：Desktop 侧三步

1. **装移动端并登录同账号** —— 登录后移动端自动与 IDE 账号关联（`qoder.com/mobile`）。
2. **开启「允许 Qoder 移动端控制当前设备」** —— 位置：Desktop `设置 > 移动端`。开启后移动端可访问该设备上**已创建任务的本地文件夹**，从而远程查看和操作 Quest 任务。
3. **开启「保持电脑处于唤醒状态」** —— Qoder IDE 运行期间阻止电脑睡眠。

> ⚠️ 最常见的失败原因：电脑进入睡眠 → 远程连接中断 → 正在运行的 Quest 任务无法被远程访问。官方建议使用远程控制期间**始终保持该开关开启**。

### 连接建立：CLI 侧两种模式

| 模式 | 命令 | 前提 | 场景 |
|---|---|---|---|
| 远程控制模式 | 已有 TUI 会话中执行 `/remote-control`（显示二维码），`/remote-control stop` 停止 | 已有会话在跑 | 临时离开，继续监控当前任务 |
| 守护进程模式 | `qodercli remote-control` | 无需先建会话 | 电脑待命，手机随时派活 |

细节见 [[cli-cloud-remote]]。

### 移动端能做的五件事

| 能力 | 说明 |
|---|---|
| **远程控制** | 用手机接管电脑上正在运行的任务，离开工位后继续跟进 |
| **任务一屏掌控** | 集中查看**运行中 / 已就绪 / 已归档**三类任务状态，快速判断进度 |
| **审批关键操作** | 任务卡在待确认步骤时，先看任务上下文再决定是否放行，减少阻塞时长 |
| **执行前审核方案** | 开启 **Plan 模式**后，在执行前于移动端审阅方案是否符合预期，再放行进入执行阶段 |
| **7×24 连续推进** | 人离开、任务不停；把「必须守在电脑前」转为「只在关键节点介入」 |

### App vs Web：差异很小，按场景选

两端的核心能力一致（远程控制 + 统一会话列表 + 云端任务），差别集中在获取方式与形态：

| 维度 | 手机 App | 浏览器网页版 |
|---|---|---|
| 安装 | 需从应用商店安装，受上架地区限制（见 [[mob-app]]） | **无需安装**，任意浏览器登录即可（笔记本 / 平板 / 同事电脑） |
| 典型设备 | 手机（通勤、会议间隙、离工位） | 笔记本、平板、临时借用的电脑、第二屏 |
| 远程控制本机任务 | ✅ | ✅ |
| 云端发起新任务 | ✅ New Task 页选 Cloud | ✅ New Task 页选 Cloud |
| 连接本机运行 | ✅ Connect to your computer | ✅ 连接到本地电脑 |
| 会话列表统一展示云端 + 本地任务 | ✅ | ✅ |
| 审批 / Plan 审核 | ✅（官方明确列出） | 会话列表中「待审批」集中可见 |
| 无网 / 无商店时的兜底 | H5 版 `qoder.com/m`、CN 版 `qoder.com.cn/m` | 本身即浏览器方案 |

选择规则：**手边只有手机 → App（或 H5）；手边有任意带浏览器的设备 → 网页版更快，不用装东西。**

### 与云端任务的关系

| 维度 | 远程控制 | 云端任务 |
|---|---|---|
| 任务执行位置 | 你的电脑 | Qoder 云端环境 |
| 电脑是否必须开机 | **必须**，且不能睡眠 | 不需要 |
| 代码来源 | 本机任务的项目文件夹 | GitHub 仓库 + 分支 |
| 前置配置 | Desktop 开两个开关 / CLI 起 remote-control | 关联 GitHub 账号并授权仓库 |
| 会话列表 | 与云端任务并列展示 | 与本地任务并列展示 |

## 交叉引用

- [[mob-app]] — 移动端入口、版本体系与上架地区
- [[mob-cloud-tasks]] — 另一条链路：任务在云端跑，不依赖本机
- [[desktop-quest]] — 被接管的 Quest 任务及其状态（Running / Action Required / Ready / Error）
- [[cli-cloud-remote]] — CLI 的远程控制两种模式与 Cloud Mode
- [[cli-session]] — CLI 会话形态，远程控制模式的前提
- [[jb-vs-desktop]] — JetBrains 插件不在可接管范围
- [[desktop-agent-mode]] — Plan / 审批发生在 Agent 执行流程中的哪一步

## 来源

- raw/mobile/app/remote-control.md [official-docs] 2026-08-15
- raw/mobile/web/remote-control.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/remote-control.md [official-docs] 2026-08-15
- raw/qodercli/remote-control.md（经 wiki/qodercli/guides/cli-cloud-remote.md 转引）[official-docs] 2026-08-15
- 「插件不可被接管」「Web 端审批能力对齐 App」两项为文档缺省推断 [inferred] 2026-08-15
