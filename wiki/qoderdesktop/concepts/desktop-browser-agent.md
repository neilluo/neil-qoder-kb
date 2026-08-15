# Browser Agent（浏览器智能体）

> 通过 `/browser` 让 Agent 直接操作浏览器 —— 导航、提取内容、交互与截图感知，把 Web 页面变成可编程的上下文来源与验证手段。

## 概述

Browser Agent 补上了纯代码 Agent 的盲区：需要"看网页、点按钮、读渲染结果"的任务。它既能作为信息获取通道（读文档、抓页面数据），也能作为验证通道（前端改完后自己开页面看效果）。在对话中输入 `/browser` 显式调用。

## 详细内容

### 两种浏览器类型

| 类型 | 特点 | 适用 |
|------|------|------|
| **内置浏览器** | Qoder 自带，环境干净、与本地会话隔离 | 抓公开页面、通用网页任务 |
| **本地 Chrome** | 复用你已登录的本地 Chrome | 需要登录态、依赖已装扩展的场景 |

> 选本地 Chrome 意味着 Agent 在你的真实登录态下操作，权限暴露面更大 —— 涉及敏感账号时优先内置浏览器。[inferred]

### 四类能力

| 能力 | 说明 |
|------|------|
| **导航** | 打开 URL、前进后退、跳转 |
| **提取** | 读取页面文本与结构化内容 |
| **交互** | 点击、填表、提交等页面操作 |
| **截图感知** | 截图后基于视觉理解页面（依赖多模态，Lite 档不支持，见 [[desktop-model-system]]） |

### 典型用法

- **前端自测闭环**：Agent 改完前端代码后自己开页面验证渲染与交互；这也是 Editor 行为推荐卡片里 **Run Feature Test** 的实现基础（检测到前端文件变更时触发浏览器验证），见 [[desktop-editor]]。
- **文档/资料取证**：把外部文档页作为上下文来源，配合 [[desktop-context-engineering]] 的引用体系。
- **Experts 协同**：调研员角色用 Browser Agent 取证，UI 操作者用 Computer Use 操作桌面应用，分工清晰，见 [[desktop-experts]]。

### 安全限制（官方明示）

1. **不要在浏览器交互中输入敏感信息**（密码、密钥、支付信息）—— Agent 的操作与页面内容会进入模型上下文。
2. **页面兼容性**：复杂 SPA、强反自动化的站点可能无法正常操作。
3. **结果可信度**：页面内容与截图理解都可能出错，关键结论需人工复核。

配合 [[desktop-hook-system]] 的 `PreToolUse` 可对浏览器类工具调用做额外拦截与审计。

### Desktop 与 CLI / 其它产品的边界

Browser Agent 依赖桌面环境（可启动的浏览器进程、本地 Chrome 配置），是 Desktop 的宿主级能力。云端环境下的浏览器/容器化访问走 Cloud Agents 的容器沙箱（见 [[container-sandbox]]）；QoderWork 侧的等价能力见 [[qw-computer-use]]。[inferred]

## 交叉引用

- [[desktop-chat-modes]] — 专用 Agent 的调用方式与可用性矩阵
- [[desktop-computer-use]] — 操作桌面应用（而非浏览器）的姊妹能力
- [[desktop-editor]] — Run Feature Test 行为推荐卡片的触发链路
- [[desktop-experts]] — 调研员 / UI 操作者角色的能力来源
- [[desktop-model-system]] — 截图感知对多模态的依赖
- [[desktop-hook-system]] — 对浏览器工具调用做拦截与审计
- [[qw-computer-use]] — QoderWork 侧的 GUI/浏览器操作能力

## 来源

- raw/qoderdesktop/user-guide/chat/browser-agent.md [official-docs] 2026-08-15
- raw/qoderdesktop/overview.md [official-docs] 2026-08-15
