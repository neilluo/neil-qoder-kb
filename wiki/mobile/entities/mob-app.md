# Qoder 移动端（App / H5 / 网页版）

> Qoder 的「第二块屏」：手机 App、H5 与浏览器网页版三种入口，用同账号接管电脑上正在跑的任务，或直接在云端发起新任务。它不是移动开发环境，而是关键节点的响应终端。

## 概述

移动端的定位很明确——**不替代电脑端开发环境**，只解决「人离开工位、任务却停在等审批」这一类断点。能做的事集中在四件：看任务进度、审批关键操作、审核 Plan 方案、在云端发起新任务。

需要特别注意的是渠道与产品体系的双重分裂：移动端分 **Qoder Mobile** 与 **Qoder CN Mobile** 两套，账号、任务、数据**互不互通**；同时不同手机系统的上架地区各不相同。选错版本会出现「登录后看不到任何任务」。

## 详细内容

### 三种入口

| 入口 | 获取方式 | 适用场景 |
|---|---|---|
| **App** | 各应用商店下载安装 | 主用入口，通勤 / 会议间隙响应审批 |
| **H5** | 手机浏览器打开 `qoder.com/m`（CN 版 `qoder.com.cn/m`） | 应用商店不覆盖你所在地区、或不想装 App |
| **网页版** | 任意浏览器登录同账号 | 笔记本 / 平板 / 同事电脑，无需安装 |

### 版本选择：两套体系不互通

| 你在用的产品 | 该装的移动端 |
|---|---|
| Qoder、Qoder CLI、Qoder IDE（Quest） | **Qoder Mobile** |
| Qoder CN、Qoder CN CLI、Qoder CN IDE（Quest） | **Qoder CN Mobile** |

> ⚠️ 两个产品体系的**账号、任务和数据互不互通，请勿混用**。排查「移动端登录成功但任务列表为空」时，先确认版本是否与桌面端体系一致。

### 上架地区（按系统区分）

**Qoder Mobile**

| 平台 | 商店 | 覆盖 | 地区 |
|---|---|---|---|
| iOS | App Store | 16 个国家或地区 | 中国香港、中国澳门、中国台湾、日本、印度、新加坡、马来西亚、加拿大、巴基斯坦、印度尼西亚、澳大利亚、土耳其、菲律宾、泰国、埃及、阿拉伯联合酋长国 |
| Android | Google Play | 16 个国家或地区 | 中国大陆、中国香港、中国澳门、中国台湾、日本、印度、新加坡、马来西亚、加拿大、巴基斯坦、印度尼西亚、澳大利亚、土耳其、菲律宾、泰国、埃及 |
| HarmonyOS | 华为应用市场 | 11 个国家或地区 | 中国大陆、中国香港、中国澳门、中国台湾、日本、新加坡、马来西亚、加拿大、印度尼西亚、土耳其、菲律宾 |

关键差异：**iOS 版 Qoder Mobile 不含中国大陆**，而 Android / HarmonyOS 版含；阿拉伯联合酋长国仅 iOS 覆盖；埃及不在 HarmonyOS 覆盖范围内。中国大陆的 iPhone 用户应走 **Qoder CN Mobile**。

**Qoder CN Mobile**：已在中国大陆的 App Store、小米应用商店、vivo 应用商店、OPPO 软件商店、荣耀应用市场、华为应用市场上线。

**下载不了时**：改用 H5 版（`qoder.com/m` 或 `qoder.com.cn/m`），选与桌面端体系一致的版本。

### 能力范围

| 能做 | 不能做 |
|---|---|
| 查看运行中 / 已就绪 / 已归档任务（一屏看全） | 替代电脑端的编码环境 |
| 审批任务中的关键操作 | 精细的代码编辑与调试 |
| Plan 模式下执行前审核方案 | 本机环境的运维操作 |
| 远程接管电脑上运行的 CLI / IDE 任务（见 [[mob-remote-control]]） | 接管 JetBrains 插件的任务 `[inferred]` |
| 在云端环境直接发起新任务（见 [[mob-cloud-tasks]]） | — |

前置条件：移动端与桌面端必须**使用相同账号登录**；远程控制还需在桌面端打开对应开关。

### 与桌面端 / CLI 的关系

移动端本身不执行任务，它是**控制面**：任务的执行位置要么是你的电脑（远程控制，见 [[desktop-quest]] / [[cli-cloud-remote]]），要么是 Qoder 的云端环境（见 [[mob-cloud-tasks]]）。因此移动端的能力上限由被接管的那一端决定。

## 交叉引用

- [[mob-remote-control]] — 远程控制机制：App / Web 两端如何连到本机 IDE 与 CLI
- [[mob-cloud-tasks]] — 云端任务的创建与跟进，及与 Cloud Agents 的关系
- [[desktop-quest]] — 被远程接管的主要对象：Desktop 的 Quest 任务
- [[cli-cloud-remote]] — CLI 侧的远程控制与 Cloud Mode
- [[jb-vs-desktop]] — JetBrains 插件不在移动端可接管范围内
- [[acct-credit]] — 云端任务同样消耗 Credits

## 来源

- raw/mobile/app/download.md [official-docs] 2026-08-15
- raw/mobile/app/remote-control.md [official-docs] 2026-08-15
- raw/mobile/web/remote-control.md [official-docs] 2026-08-15
- 「插件任务不可被接管」：mobile 与 desktop 文档均只提及 CLI / IDE(Quest) [inferred] 2026-08-15
