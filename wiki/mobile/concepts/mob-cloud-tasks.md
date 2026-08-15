# 移动端云端任务

> 不依赖本机：在手机 App 或浏览器网页版直接选云端环境 + GitHub 仓库分支发起任务，Qoder 在云端跑完，本地电脑可以关机。云端任务与本地任务并列在同一个会话列表中跟进。

## 概述

云端任务是移动端的第二条链路（第一条是 [[mob-remote-control]]）。区别只有一个但很关键：**任务的执行位置在 Qoder 云端环境，不占用也不需要你的本地机器**。因此它适合「手边没有电脑」「在路上想直接交付」「不想让笔记本一直开着」的场景。

代价是代码来源必须是 **GitHub 仓库**——云端环境没有你本机的工作区，所以必须通过仓库 + 分支来定位要改的代码。

## 详细内容

### 四步创建流程（App 与 Web 一致）

| 步骤 | App | 网页版 |
|---|---|---|
| ① 选运行环境 | **New Task** 页选环境（默认 **Default**）：**Cloud** 云端运行，或 **Connect to your computer** 接管本机 | New Task 页选 **Cloud**，或连接到本地电脑 |
| ② 选仓库与分支 | 关联 GitHub 账号 → 点输入区上方 **Repository** / **Branch** 下拉选择 | 同 |
| ③ 描述任务并发送 | 输入框写需求（如 *"generate ui from screenshot"*）→ 发送 | *"What do you want Qoder to do?"* 输入框写需求 → 发送 |
| ④ 跟进 | 会话列表中查看，云端任务与本地任务**并列展示** | 同 |

> 环境选择即链路选择：选 **Cloud** = 本页描述的云端任务；选 **Connect to your computer** = 走 [[mob-remote-control]]。两者创建入口相同，事后从会话列表里不易分辨，建任务时就要想清楚。

### 仓库找不到怎么办

列表里没有目标仓库 = Qoder 没有该仓库的访问权限。解法：

- App：点 **Install Qoder on GitHub**，在该仓库中安装 Qoder AI App
- 网页版：直接在 GitHub 上为该仓库安装 Qoder AI App

安装后即获访问权限。GitHub 侧的授权模型与产物回流机制见 [[github-integration]]。

### 云端运行的四个特性

| 特性 | 说明 |
|---|---|
| **不占本地资源** | 任务在云端执行，你可以在笔记本上继续做别的事 |
| **按需启动、自动管理资源** | 云端环境自动伸缩，无需你运维 |
| **无需安装（Web）** | 任意浏览器登录同账号即可发起与跟进 |
| **产物回流仓库** | 任务产出可推回代码仓库，回到 IDE 中审阅或提 PR |

因此典型闭环是：**移动端 / 浏览器发起 → 云端执行 → 推回分支 → 回到 [[desktop-quest]] 或本地 IDE 审阅提 PR**。

### 会话列表：两类任务混排

云端任务与本地任务在同一个列表中展示，进度、状态、待审批集中可见。好处是统一入口不用切工具；代价是**看不出某个任务跑在哪**——判断依据只有创建时选的环境。排查「任务为什么在电脑睡眠后停了」时，先确认它是本地任务还是云端任务。

### 与 Cloud Agents / CLI Cloud Mode 的关系

三者都指向「Qoder 云端执行任务」，但入口与抽象层级不同：

| 入口 | 抽象 | 面向 |
|---|---|---|
| 移动端 / 网页版云端任务 | 选环境 + 仓库分支 + 一句自然语言 | 终端用户，零配置 |
| CLI `qodercli --remote` | 创建 Cloud Session，流式输出到本地终端，完成后给 Web 会话 URL（见 [[cli-cloud-remote]]） | 开发者，脚本可组合 |
| Cloud Agents API | 显式管理 [[agent]] / [[environment]] / [[session]] 等资源 | 平台集成方 |

移动端云端任务与 Cloud Agents 的 [[session]] 很可能是同一套云端会话基础设施的不同外观（CLI 的 `--remote` 明确"创建 Cloud Session"并给出 Web 端会话 URL），但移动端文档未暴露 Session ID、环境定义等底层概念，也未说明二者数据是否互通 `[inferred]`。需要显式控制环境镜像、密钥、权限策略时，应走 Cloud Agents 侧（见 [[cloud-use]]）。

## 交叉引用

- [[mob-app]] — 移动端入口与版本体系
- [[mob-remote-control]] — 另一条链路：任务在本机跑，需电脑保持唤醒
- [[session]] — Cloud Agents 的 Session：云端任务的底层对应概念
- [[environment]] — 云端执行环境的显式定义（Cloud Agents 侧）
- [[github-integration]] — GitHub 授权、仓库访问与产物回流
- [[cli-cloud-remote]] — CLI 的 Cloud Mode（`--remote`），同类能力的终端入口
- [[desktop-quest]] — 云端产物回流后的审阅与提交入口
- [[cloud-use]] — 需要精细控制云端环境时的路径

## 来源

- raw/mobile/app/cloud-tasks.md [official-docs] 2026-08-15
- raw/mobile/web/cloud-tasks.md [official-docs] 2026-08-15
- raw/mobile/web/remote-control.md [official-docs] 2026-08-15
- 与 Cloud Agents Session / CLI Cloud Mode 的同源判断 [inferred] 2026-08-15
