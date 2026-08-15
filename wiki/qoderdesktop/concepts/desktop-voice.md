# 语音能力（Qoder Voice 与语音输入）

> 两套独立能力：**语音输入**（麦克风图标，语音转文字，Editor / Quest 都可用）与 **Qoder Voice**（全双工实时语音对话，**仅 Quest 窗口**，屏幕上下文 Appshot **仅 macOS**）。

## 概述

不要把两者混为一谈：语音输入只是"用说话代替打字"，说完变成文本再走正常流程；Qoder Voice 是一条独立的实时语音通道，有悬浮球、全双工对话、声纹识别和屏幕感知，且**Editor 的 Chat 面板里没有实时语音**。

## 详细内容

### 语音输入（Voice Input）

| 项目 | 说明 |
|------|------|
| 入口 | 输入框的**麦克风图标** |
| 行为 | 语音转文字，填入输入框后按正常流程发送 |
| 可用范围 | **Editor 与 Quest 均可用** |
| 语言支持 | **取决于系统语音识别服务**，不是 Qoder 自带的识别引擎 |

语言识别不准时应去系统设置里调语音识别语言，改 Qoder 设置没用。

### Qoder Voice（实时语音对话）

**可用范围（硬约束）**：**仅 Quest 窗口**。Editor 的智能会话面板**不支持**实时语音，见 [[desktop-editor]]。

**三个入口 / 三种结束方式**：可从 Quest 界面的语音入口启动，同样有三种方式结束会话（挂断按钮、语音指令、关闭窗口）。

### 悬浮球（Floating Ball）

| 维度 | 细节 |
|------|------|
| 状态 | **8 种状态**（空闲 / 聆听 / 识别 / 思考 / 说话 / 执行 / 暂停 / 错误 等） |
| 外观 | **3 种外观**可选 |
| 贴边 | 支持贴附屏幕边缘，**拖动阈值 4px** |
| 悬停控制条 | 悬停浮现，**3 个按钮** |

### Appshot（屏幕上下文）—— 仅 macOS

**Appshot 让语音会话能看到你屏幕上的应用窗口内容**，是"说这个报错怎么办"这类指代式提问能成立的前提。

⚠️ **仅 macOS 支持**，这是硬门禁。Windows 上语音会话没有屏幕上下文，只能靠口述描述。需要视觉上下文的跨平台方案走 [[desktop-computer-use]] 或 [[desktop-browser-agent]]。

### 设置项

| 设置 | 说明 |
|------|------|
| 快捷键 | 唤起/结束语音会话 |
| 音色 | **Anna** / **Lily** |
| 语速 | 可调 |
| **声纹识别** | 需录制约 **10 秒**、**16 kHz** 采样；**默认关闭** |
| Appshot | 屏幕上下文开关（仅 macOS 有效） |

声纹识别默认关，多人环境（开放办公区、会议室）下建议开启，否则旁人说话也会被当成指令。[inferred]

### 连接与平台限制

- **单路连接**：同一时间只有一路语音会话。
- **不自动重连**：网络抖动断开后需手动重新发起 —— 长时间语音任务不适合弱网环境。
- **全双工**：可以在 Agent 说话时打断它。
- **Linux Wayland 受限**。

### 从语音任务 Fork 的行为（易误解）

从一个语音 Quest **Fork** 出来的是**普通 Agent Quest，不继承语音能力**。想继续语音必须重新发起语音会话。Fork 机制本身见 [[desktop-scheduled-tasks]]。

### Desktop 与 CLI 的差异边界

实时语音是纯桌面 GUI 能力（悬浮球、音频设备、屏幕捕获），CLI 无对应实现。移动端的语音/远程交互见 [[mob-remote-control]]。

## 交叉引用

- [[desktop-quest]] — Qoder Voice 的唯一宿主视图
- [[desktop-editor]] — Chat 面板只有语音输入、没有实时语音
- [[desktop-chat-modes]] — 语音能力在各视窗/模式下的可用性矩阵
- [[desktop-computer-use]] — 跨平台获取视觉上下文的替代方案
- [[desktop-context-engineering]] — 语音转文字后的上下文组织
- [[desktop-scheduled-tasks]] — Fork 后不继承语音能力
- [[mob-remote-control]] — 移动端侧的远程交互能力

## 来源

- raw/qoderdesktop/user-guide/quest/qoder-voice.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/context/voice-input.md [official-docs] 2026-08-15
