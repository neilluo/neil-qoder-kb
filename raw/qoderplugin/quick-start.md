# 快速入门

Qoder 插件将 Agentic 编码引入 JetBrains IDE，助力开发者在不离开 IDE 的情况下体验 AI 智能体。

<Steps>
  <Step title="步骤 1：开始之前">
    1. 确保你的操作系统为 macOS、Windows 或 Linux。
    2. 下载并安装兼容版本的 JetBrains IDE（2020.3 或更高版本）。Qoder 支持所有 JetBrains IDE，如 IntelliJ IDEA、Android Studio、PyCharm、GoLand、CLion 等。
  </Step>

  <Step title="步骤 2：安装插件">
    **方法一：从 JetBrains 插件市场安装**

    1. 打开 JetBrains IDE，进入 **Settings** 页面（macOS 按 `⌘ ,`，Linux/Windows 按 `Ctrl Alt S`）。
    2. 在搜索框输入 `Qoder` 并按 `Enter`，快速找到 Qoder 插件。
    3. 点击 **安装**。

    **方法二：手动安装**

    如果从 JetBrains IDE 的插件市场安装 Qoder 插件时遇到问题，可按以下步骤手动安装：

    1. 点击以下链接并下载安装包：

       [Qoder\_JetBrains\_latest](https://download.qoder.com/qoderjb/qoder-jetbrains-latest.zip)
    2. 打开 JetBrains IDE，进入 **Settings** 页面。
    3. 选择 **Plugins**。
    4. 点击设置图标，选择 **Install Plugin from Disk**。
    5. 选择下载的 `.zip` 文件进行安装。

    安装完成后，记得重启 JetBrains IDE。
  </Step>

  <Step title="步骤 3：登录">
    1. 点击右侧导航栏中的 Qoder 图标。
    2. 在出现的智能会话面板中点击 **登录**。
  </Step>

  <Step title="步骤 4：打开项目">
    可选择打开本地项目，或从 GitHub 克隆示例项目。
  </Step>

  <Step title="步骤 5：探索功能">
    - **在编辑器中触发代码建议**

    1. 输入部分代码片段或用自然语言描述代码需求。示例：“Initialize a list.”
    2. 按 `⌥ P`（macOS）或 `Alt P`（Windows/Linux），建议会自动出现。
    3. 按 **Tab** 接受建议。

    Qoder 插件的代码建议支持多行编辑与实时自动补全。

    - **发起行间会话**

    使用行间会话在代码编辑器中直接获取 AI 帮助。

    1. 在代码编辑器中按 `⌘ ⇧ I`（macOS）或 `Ctrl Shift I`（Windows/Linux），将打开智能会话窗口。
    2. 输入你的诉求并按 **Enter**。示例：“添加处理文件更新的方法”
    3. 如需 AI 生成的代码建议，按 `⌘ ⏎`（macOS）或 `Ctrl Enter`（Windows/Linux）。

    - **开始智能会话**

    点击 IDE 导航栏中的 Qoder 图标，或按 `⌘ ⇧ L`（macOS）或 `Ctrl Shift L`（Windows/Linux），开始智能问答或智能体模式下处理更复杂的任务。

    1. 在右侧的智能会话面板中输入你的需求。示例：“为所选的方法生成单测并运行”
    2. 按 **Enter**。智能体将生成包含相关测试用例的测试文件。
    3. 按提示点击 **运行** 执行测试。
  </Step>
</Steps>
