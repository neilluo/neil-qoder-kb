# Desktop 快速开始

> 下载 → 登录 → 打开项目 → 体验 NEXT / 行间会话 / Ask、Agent / Quest，5 分钟上手 Qoder Desktop 的四大交互入口。

## 概述

Desktop 的入口不是一个而是四个，各管一段：NEXT 管"下一笔改动"，行间会话管"这几行怎么写"，Chat 面板（Ask / Agent）管"这个功能怎么做"，Quest 管"这件事交给你了"。先分清用哪个入口，比学任何单一功能都重要。个人版目前向所有用户提供免费试用（期限可能调整）。

## 详细内容

### 1. 下载并安装

1. 从 <https://qoder.com/download> 下载安装程序；
2. 双击安装；
3. 双击 Qoder IDE 图标启动。

启动即崩溃、白屏或登录页打不开，直接跳 [[desktop-troubleshooting]]。

### 2. 登录

1. 右上角用户图标，或按 `⌘⇧,`（macOS）/ `Ctrl+Shift+,`（Windows）→ **登录**；
2. 在打开的网页中**注册**，或用 **Google / GitHub** 账号直接注册；
3. 返回 IDE 即完成。

企业网络环境下登录卡住通常是代理问题，见 [[desktop-troubleshooting]] 的网络与代理小节。

### 3. 打开项目

| 方式 | 操作 |
|------|------|
| 本地项目 | 点 **打开**，或 `⌘O`（macOS）/ `Ctrl+O`（Windows） |
| 克隆仓库 | 点 **Clone repo** → 输入 URL 点 **Clone from URL**，或 **Clone from GitHub** |

首次打开会触发代码索引；索引上限与自动跳过规则见 [[desktop-context-engineering]]。

### 4. 四大入口速览

| 入口 | 快捷键 | 定位 | 详情 |
|------|--------|------|------|
| **NEXT** | `⌥P` / `Alt+P` 唤出，**Tab** 接受 | 光标处的上下文编辑建议，支持多行编辑 | [[desktop-editor]] |
| **行间会话** | `⌘I` / `Ctrl+I`，`⌘⏎` / `Ctrl+Enter` 应用 | 在代码上下文里直接生成代码 | [[desktop-editor]] |
| **Chat（Ask / Agent）** | `⌘L` / `Ctrl+L` | Ask 以问答为主，Agent 适合多文件修改与实现 | [[desktop-chat-modes]] |
| **Quest** | Editor 右上角打开独立视窗 | **自主委派**长程多步任务，看板 + 进度 + 产物 | [[desktop-quest]] |

### 上手后的推荐路径

1. **先配 Rules**：把项目编码约定写进 `.qoder/rules`，后续所有输出质量都受益，见 [[desktop-rules]]。
2. **生成 Repo Wiki**：让 Agent 先理解项目结构，减少每轮重复探索，见 [[desktop-knowledge-engine]]。
3. **长任务上 Quest + Worktree**：避免污染当前工作区，见 [[desktop-execution-env]]。
4. **想清楚再动手的任务用 Spec 驱动**：见 [[desktop-spec-driven]]。
5. **选对模型档位**：省 Credits 的最大杠杆在这里，见 [[desktop-model-system]]。

### 常见首日困惑

| 现象 | 原因 |
|------|------|
| Chat 面板里找不到实时语音 | 实时语音**仅 Quest 窗口**，Editor 只有语音转文字，见 [[desktop-voice]] |
| `/computer-use` 在 Quest 里灰着 | Quest 仅 **Experts 模式**支持，见 [[desktop-computer-use]] |
| `/ultra-review` 不可用 | Quest 的 Agent 模式不支持，见 [[desktop-ultra-review]] |
| 规则写了不生效 | 活跃规则合计超 100,000 字符被静默截断，见 [[desktop-rules]] |

## 交叉引用

- [[desktop-editor]] — NEXT、行间会话、Chat 面板的完整说明
- [[desktop-quest]] — Quest 视窗与长程任务委派
- [[desktop-chat-modes]] — Ask / Agent / Plan Agent 与专用 Agent 的选型
- [[desktop-rules]] — 上手第一件事：配置项目规则
- [[desktop-knowledge-engine]] — 让 Agent 理解项目
- [[desktop-troubleshooting]] — 安装、登录、网络问题的处置手册
- [[desktop-model-system]] — 模型档位与成本
- [[desktop-execution-env]] — 长任务的隔离执行

## 来源

- raw/qoderdesktop/quick-start.md [official-docs] 2026-08-15
- raw/qoderdesktop/overview.md [official-docs] 2026-08-15
