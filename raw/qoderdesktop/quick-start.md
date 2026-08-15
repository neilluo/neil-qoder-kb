# 快速入门

本文将带你通过实操项目，以个人用户的身份体验 Qoder 的核心功能。完成后，你将熟悉 **NEXT**（下一条编辑建议）、行间会话，以及右侧会话中的 **Ask / Agent**。当你需要 **自主委派** 长程、多步任务时，可打开 **Quest** 独立视窗，把执行交给 Agent 持续推进，并在同一工作台查看看板、进度与产物。这些是进行 AI 辅助编码与自主委派的关键入口。详见 [聊天总览](./user-guide/chat/overview)、[NEXT](./user-guide/next-edit-suggestion)、[行间会话](./user-guide/inline-chat)、[Quest 总览](./user-guide/quest/overview)。

<Note>
  Qoder 个人版目前向所有用户提供免费试用。试用期限可能会调整。最新信息请查看产品更新。
</Note>

<Steps>
  <Step title="下载并安装 Qoder">
    1. 从 [https://qoder.com/download](https://qoder.com/download) 下载安装程序。
    2. 双击文件开始安装。
    3. 双击 Qoder IDE 图标启动 Qoder。
  </Step>

  <Step title="登录">
    1. 在 Qoder IDE 右上角，点击用户图标，或使用键盘快捷键（`⌘` `⇧` `,`（macOS）或 `Ctrl` `Shift` `,`（Windows）），然后选择 **登录**。
    2. 在打开的网页中：

    - 点击底部的 **注册** 并完成注册，或
    - 使用 Google 或 GitHub 账号直接注册。

    3. 返回 Qoder IDE。登录完成，即可开始使用。
  </Step>

  <Step title="打开项目">
    可选择使用本地项目，或从 GitHub 克隆示例项目。

    - **使用本地项目**
      1. 点击 **打开** 或使用键盘快捷键：
      - macOS：`⌘` `O`
      - Windows：`Ctrl` `O`
      2. 浏览到项目文件夹，选择文件并打开。
    - **克隆代码库**
      1. 点击 **Clone repo**。
      2. 在顶部搜索栏中：
         - 输入项目 URL 并点击 **Clone from URL**，或
         - 点击 **Clone from GitHub** 并按提示操作。
      3. 按步骤完成项目克隆。
  </Step>

  <Step title="探索功能">
    - **使用 NEXT（下一条编辑建议）**

    NEXT 在光标处提供基于上下文的编辑建议，帮助你快速开始 AI 辅助编码。

    1. 输入部分代码或自然语言描述你的需求，例如：“初始化一个 list”。
    2. 按 `⌥` `P`（macOS）或 `Alt` `P`（Windows）唤出建议。
    3. 按 **Tab** 接受当前建议。

    NEXT 支持多行编辑与流畅补全；完整能力见 [NEXT](./user-guide/next-edit-suggestion)。

    - **发起行间对话**

    使用行间会话在代码上下文中直接获得 AI 帮助。

    1. 在编辑器中按 `⌘` `I`（macOS）或 `Ctrl` `I`（Windows）打开行间会话。
    2. 输入请求并发送，例如：“新增一个文件上传处理函数”。
    3. 按 `⌘` `⏎`（macOS）或 `Ctrl` `Enter`（Windows）应用生成代码。

    详见 [行间会话](./user-guide/inline-chat)。

    - **在右侧会话中使用 Ask / Agent**

    按 `⌘` `L`（macOS）或 `Ctrl` `L`（Windows）打开 **Chat** 面板，在工具栏选择 **Ask** 或 **Agent** 处理更复杂任务。

    1. 在右侧输入请求，例如：“为这个函数创建并运行测试”。
    2. 发送后按 Ask 或 Agent 的提示应用变更或执行命令。
    3. 按界面提示运行测试或确认操作。

    **Ask** 以问答为主；**Agent** 适合多文件修改与实现。

    - **打开 Quest 视窗**

    **Quest** 面向 **自主委派**：在独立视窗中发起长程、多步任务，由 Agent 持续执行；你可在同一工作台查看看板、进度与产物并审查交付。详见 [Quest 总览](./user-guide/quest/overview)。
  </Step>
</Steps>
