# 概览

Qoder 是一款面向真实软件开发的 Agentic 编码平台。借助 **Qoder 插件**，Agentic 编码将被带入 **JetBrains IDEs**，让开发者在熟悉的 IDE 中即可使用 AI Agent 进行编码工作，无需切换环境。

提供代码智能生成、智能问答、多文件修改、编程智能体等能力，思考更深入、编码更高效、构建更出色，为开发者带来高效、流畅的编码体验。

<div id="code-suggestion-codebase-aware-code-completion">
  ## **代码建议：具备代码库感知的代码补全**
</div>

Qoder 的代码补全引擎不止于单文件分析，还能理解你整个项目的 context。通过分析代码库、依赖项与既有模式，它可提供在语法上正确、在架构上也保持一致的智能建议。

**关键能力：**

- **函数生成：** 生成完整的函数与代码块，而不仅是单行代码。
- **行间建议预测（NEXT）：** 基于当前完整代码的上下文，预判你的下一步编码动作。
- **架构一致性：** 建议与项目现有的设计模式和编码风格保持一致，减少重构开销。

此功能旨在让你保持心流，尽量减少重复编码，使你专注于更高层次的问题求解。

<div id="ask-mode-conversational-problem-solving">
  ## **智能问答模式：对话式问题解决**
</div>

智能问答模式是在 IDE 内可直接咨询的集成 AI 专家。它将庞大的技术文档知识库与对你项目代码的实时理解相结合，提供准确且具备上下文感知的答案。

**适用于：**

- **调试代码：** 粘贴代码片段与错误信息，获取逐步的调试指导。
- **排查运行时错误：** 弄清晦涩错误的根因，并获得可执行的解决方案。
- **解释概念：** 询问不熟悉的 API、库或编程概念的说明。
- **探索方案：** 在动手编码前讨论实现策略与架构选型。

智能问答模式让你无需切换到浏览器，保持开发流程顺畅、不间断。

<div id="agent-mode-autonomous-task-completion">
  ## **智能体模式：自主完成任务**
</div>

智能体模式支持你将复杂的多步骤开发任务委托给 Qoder。只需用自然语言描述你的目标，智能体将会自主制定计划并端到端执行。

**工作原理：**

1. **目标（Objective）：** 你提供一个编码目标（例如：“将 `UserService` 重构为使用 async/await”）。
2. **规划（Planning）：** 智能体将目标拆解为一系列合理的步骤。
3. **执行（Execution）：** 智能体将自主决策使用所需工具完成编码工作。

**集成工具：**

- 代码库搜索
- 文件读取与编辑
- 集成终端（用于运行命令，例如：`npm install`、`git commit`）

开发者可将智能体用于端到端任务，例如实现新功能、编写单元测试，或进行大规模重构等。

<div id="customization-mcp-project-rules">
  ## **自定义：MCP 与 AI 规则**
</div>

Qoder 可以通过两种主要机制，精准贴合你的项目需求与团队规范。

- **项目特定规则：** 在 `.qoder/rules` 目录中创建配置文件，可为 Qoder 指定项目的专有约定。这样可确保其建议与操作符合你偏好的框架、编码风格与架构模式。
- **模型上下文协议（MCP）：** MCP 是一种集成层，使 Qoder 能连接到外部数据源。你可以用它提供额外的 context，例如公司的内部文档、私有 API 或数据库架构，从而使 Qoder 生成完全符合你专有系统的代码。

<div id="supported-jetbains-ides-and-versions">
  ## 支持的 JetBrains IDE 与版本
</div>

需要 JetBrains IDE **2020.3 或更高版本**。该插件在本地与远程开发环境中均完全兼容。

**支持的 IDE 包括：**

- IntelliJ IDEA
- Android Studio
- PyCharm
- GoLand
- CLion
- …以及其他 JetBrains IDEs。

**远程开发：**

- 该插件在 JetBrains 远程开发工作流中（包括 SSH、WSL 和 Dev Containers）可正常完整运行。

<div id="sign-up-for-qoder">
  ## 注册 Qoder
</div>

欢迎每位开发者[注册](https://qoder.com/users/sign-up) Qoder 账号，成功注册后可获得 300 Credits。若需要更多，可以随时购买套餐。关于我们为个人与企业提供的方案，请访问 [https://qoder.com/pricing](https://qoder.com/pricing) 。
