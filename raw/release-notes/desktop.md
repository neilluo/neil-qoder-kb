# IDE 更新日志

> IDE 的版本更新记录。

本文汇总 IDE 的版本更新记录，按发布时间倒序排列。

<div id="1241-2026-08-12" />

<Update label="2026年08月12日" description="1.24.1">
  ### Qoder 桌面应用名称调整为 Qoder IDE

  ### 公告

  自 1.24.0 起，应用展示名称正式更新为 Qoder IDE。本次调整不影响现有功能、用户数据及账单协议。

  #### 【预告】1.25.0 版本将同步调整安装目录与主程序名称（2026 年 8 月 18 日生效）

  下周发布的 1.25.0 版本将进一步调整安装目录与主程序名称，具体如下：

  - **macOS**：路径调整为 `Qoder IDE.app/Contents/MacOS/Qoder`。
  - **Windows**：目录调整为 `Qoder IDE`，主程序更名为 `Qoder IDE.exe`。
  - **Linux**：包名调整为 `qoder-ide`，主程序路径更名为 `/usr/share/qoder-ide/qoder-ide`。

  若您的企业环境使用了安全白名单、自动化部署或分发管控，请于 8 月 18 日前更新相关路径配置，以免影响下周新版本的使用。

  ### 功能

  - **代码评审默认范围调整为对话级**：通过内置指令触发评审时，默认评审当前会话相关改动。
  - **Spec 使用体验优化**：支持复制内容、便捷打开所在路径，并可跳转至下载后的路径。

  ### 优化

  - 优化多仓库工作区下的知识检索能力，跨仓查找信息更高效。
  - 提升提示词增强能力，支持通过 Slash Command 更快捷地触发相关操作。
  - Hook 执行支持传入参数，增强自动化流程的灵活性与可配置性。
  - 完善潜在危险命令识别能力，覆盖更多高风险 Git 子命令并增强执行前提醒。
</Update>

<div id="1230-2026-08-07" />

<Update label="2026年08月07日" description="1.23.0">
  ### 支持通过 Deeplink 一键安装插件

  ### 特性

  - **支持通过 Deeplink 一键安装插件**：打开链接即可发起安装，插件的共享与分发更便捷。

  ### 优化

  - 优化 Editor 视窗对话标题栏的默认数量上限，超出上限对话隐藏时进行友好提示。
  - 增强任务执行进展展示，步骤推进更清晰直观。
  - 支持一键回到对话底部，快速跳转到最新消息。
  - 增强模型繁忙时的提示信息，等待场景下更清晰友好。
  - 增强模型选择器的编辑入口样式，入口更易识别。
</Update>

<div id="1221-2026-08-04" />

<Update label="2026年08月04日" description="1.22.1">
  ### 实时语音协作升级，支持侧边任务

  ### 特性

  - **Quest Live Voice 支持绑定工作区**：发起实时语音时支持选择所属工作区，语音任务将自动带入对应工程上下文，并归档到正确位置。

  {/* 图片/视频: Quest Live Voice 支持绑定工作区 */}

  - **实时语音支持声纹识别**：在设置-语音-实时语音中开启声纹识别，可以在多人或嘈杂环境中更精准识别当前用户声音。

  {/* 图片/视频: 实时语音支持声纹识别 */}

  - **支持侧边任务**：针对主任务中的细节或衍生问题，可发起关联侧边任务同步处理，不打断主线任务，提升处理效率。

  <video src="https://download.qoder.com/assets/changelog/223/1785814754004_ac550b53.mp4" controls loop muted playsInline />

  - **支持 HTTP Hooks**：在工具调用、会话等关键节点，自动将事件发送到你配置的 HTTP 接口，并依据返回结果放行、拦截或注入上下文，便于集中做安全策略、审计与外部集成。

  ### 优化

  - 在 BYOK 配置中新增上下文与思考模式的设置指引。
  - 优化目标驱动执行的默认最大轮次限制。
  - 优化新建流程的响应速度，缩短创建任务与打开相关界面的等待时间。
  - Search Agent 提示内容优化为 Markdown 结构，结果呈现更清晰易读。
  - 修复 WSL 偶现断开的问题
</Update>

<div id="1212-2026-08-02" />

<Update label="2026年08月02日" description="1.21.2">
  ### 优化与改进

  - 优化用量面板用户权益展示。
</Update>

<div id="1211-2026-08-01" />

<Update label="2026年08月01日" description="1.21.1">
  ### 定时任务全面升级

  ### 特性

  - **定时任务能力全面升级**：支持通过会话或手动配置快速创建任务，支持更多定时任务类型；新增统一管理模块，让任务查看与管理更高效便捷。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/234/1785413164533_cc42b9e0c1e76875.png" />

  ### 优化

  - 优化知识卡工具调用切换机制，增强回答过程中的工具协同稳定性。
  - SubAgent 支持调用主会话中的 Skill，增强复杂任务下的协同处理能力。
</Update>

<div id="1201-2026-07-29" />

<Update label="2026年07月29日" description="1.20.1">
  ### 输入框快捷操作与终端模式升级

  ### 特性

  - **输入框操作更便捷**：点击输入框左下角的“+”，即可添加上下文、调用命令或切换模式。同时优化了“/”命令菜单，操作更直观、内容更易读。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/222/1785141038984_2d16d6c7cc0fae6d.png" />

  - **终端新增 Full Access 模式**：启用后，终端命令可直接运行，无需逐次确认，也不受沙箱限制。该模式可能导致文件误改、数据丢失或信息泄露，请谨慎开启。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/222/1785142029548_051c78cfd0931a3d.png" />

  ### 优化

  - Hook PostToolUse 事件支持 updatedToolOutput。
  - 精简 Agent 提示词与工具描述，提升理解效率并减少无关信息干扰。
  - 优化记忆检索智能体效果，提升历史信息召回的相关性与可用性。
</Update>

<div id="1192-2026-07-28" />

<Update label="2026年07月28日" description="1.19.2">
  ### 优化与改进

  - 提升语音功能稳定性。
</Update>

<div id="1191-2026-07-28" />

<Update label="2026年07月28日" description="1.19.1">
  ### Qoder Voice — 国内首个上线实时语音交互功能的 Agentic platform

  **动口即开工：** 把想法直接说出来，直接转化为任务并持续推进，省去逐字输入的繁琐。
  **跨屏幕工作：** 悬浮球始终伴随在任何应用之上，可以把你正在看的内容变成上下文，让 Qoder 看见你的工作现场。
  **像聊天一样推进：** 通过自然的对话讨论想法、梳理思路、澄清需求，轻盈不打断心流。

  <video src="https://download.qoder.com/assets/changelog/238/1785212683779_62cfd3a9.mp4" controls loop muted playsInline />
</Update>

<div id="1182-2026-07-27" />

<Update label="2026年07月27日" description="1.18.2">
  ### 优化与改进

  - 优化子智能体模型排队体验
  - 优化最新极致模型效果
</Update>

<div id="1180-2026-07-24" />

<Update label="2026年07月24日" description="1.18.0">
  ### 优化与改进

  ### 功能

  - **RepoWiki 支持多项目知识生成**：Editor 区一次生成多项目内容，满足跨仓库知识整理与沉淀需求。
  - **用量面板新增权益到账提示**：权益到账时在用量面板收到提醒，及时掌握可用资源变化。

  ### 优化

  - **Hook 拦截原因展示增强**：新增拦截原因说明，帮助理解并快速处理。
  - **RepoWiki 生成前设置更直观**：关键设置项展示更清晰，降低配置门槛，提升生成效率。
  - **知识卡 Summary 展示增强**：应用知识卡后的摘要区域更完善，更快获取关键信息。
  - **Goal Canvas 内容更完整**：完成后生成的 Canvas 包含验证截图与代码变更，便于复盘与分享。
  - **记忆索引能力增强**：提升相关内容的检索与命中效率。
  - **修复 Canvas 分享被遮挡**：分享功能不再被新的浮层机制遮挡。
</Update>

<div id="1173-2026-07-21" />

<Update label="2026年07月21日" description="1.17.3">
  ### 问题修复

  - 修复终端执行偶现超时问题。
</Update>

<div id="1172-2026-07-21" />

<Update label="2026年07月21日" description="1.17.2">
  ### 问题修复

  - 修复 Browser Use 内置浏览器导航失败问题。
</Update>

<div id="1171-2026-07-21" />

<Update label="2026年07月21日" description="1.17.1">
  ### Better Harness 能力上线，打造更好的 harness 工程

  ### 特性

  - **Better Harness 能力上线**：新增 Better Harness 能力，可从多个维度检查项目中的 harness 工程实践并提供针对性改进建议。支持一键发起修复，由 Agent 自动分析问题并生成修复方案。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/229/1784821628472_ab87a5a4a90f5ebd.png" />

  ### 功能

  - **浏览器标注支持顶部信息栏与多选**：浏览器标注新增顶部信息栏，并支持多选操作，提升批量标注与页面信息感知效率。

  - **Editor 对话流新增当轮变更总结**：在 Editor 对话流中新增当轮对话后的变更总结，帮助用户快速回顾本次修改内容。

  - **Quest 工具区操作视图优化**：优化右边栏整体框架与布局，让信息层级更清晰、操作更顺手。

  ### 优化

  - 优化 Remote SSH 连接过程中的进程管理，提升远程开发稳定性。
  - 优化终端交互逻辑，减少常见操作中的干扰与中断感。
  - 增强项目内多工程兼容能力，支持更复杂的工程组织结构。
</Update>

<div id="1161-2026-07-20" />

<Update label="2026年07月20日" description="1.16.1">
  ### 问题修复

  - 修复 L2/L3 扫描偶现执行异常问题
</Update>

<div id="1160-2026-07-20" />

<Update label="2026年07月20日" description="1.16.0">
  ### Qoder Security 正式发布

  本次发布聚焦 AI 编码时代的安全能力。

  AI 让代码产出成倍增长，传统安全工具"发现得太晚、噪音太大、结果看不懂"的短板被进一步放大。这一版本，Qoder 把代码安全审查嵌入开发流程，支持 L1 / L2 / L3 三层渐进式扫描，让每一次代码生成、每一次对话、每一次提交都自带安全把关，并支持一键快捷修复，让每行代码提交即安全。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/233/1784454624460_3f1ea10f51a6001b.png" />

  ### 特性

  - **L1 静态检查**：面向本轮任务生成的代码，基于高危模式匹配，即时发现危险函数调用等常见风险并自动修复。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/233/1784456301010_dd9efa87dcd5592b.png" />

  - **L2 轻量扫描**：面向增量代码，深入理解代码语义，精准识别 SQL 注入、远程命令执行、敏感信息泄露等安全风险。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/233/1784512487909_fe1ce898ce321f5f.png" />

  - **L3 轻量扫描**：面向增量代码，跨文件、跨函数追踪完整数据流，挖掘单文件视角看不到的隐藏关联漏洞，分析更全面。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/233/1784513052231_700cfd915f77bb5a.png" />
</Update>

<div id="1151-2026-07-17" />

<Update label="2026年07月17日" description="1.15.1">
  ### 问题修复

  - 修复 Windows 下 NEXT 功能异常问题。
</Update>

<div id="1150-2026-07-17" />

<Update label="2026年07月17日" description="1.15.0">
  ### 企业级 MCP 统一管控

  ### 特性

  - **企业级 MCP 统一管控**：企业管理员可统一管控成员对 MCP Server 的访问，保障企业数据安全。

  ### 功能

  - **会话支持重命名**：Editor 视窗支持直接修改会话名称，便于整理和管理会话。

  - **Markdown 文件预览态支持编辑**：在 Quest 视窗中，预览 Markdown 文件时支持直接编辑，操作更便捷。

  ### 优化

  - 内置浏览器支持多标签页，可同时打开多个页面并行查看文档、网页与任务内容。
  - 优化会话流中 Markdown 与 HTML 文件预览体验。
</Update>

<div id="1141-2026-07-16" />

<Update label="2026年07月16日" description="1.14.1">
  ### 优化与改进

  - 优化底层架构与实现，提升系统稳定性和可维护性。
</Update>

<div id="1140-2026-07-15" />

<Update label="2026年07月15日" description="1.14.0">
  ### Canvas 企业内分享与标注

  ### 特性

  - **Canvas 支持分享和标注**：新增 Canvas 企业内分享能力，可便捷地将画布内容在企业内分享。同时新增 Canvas 标注能力，方便直接在画布内容上进行修改和优化。

  <video src="https://cloud.video.taobao.com/vod/Erk75Ers1XyLxatCM9VUBwFDdUgvLJNAl7b-DNDgQhw.mp4" controls="controls" width="100%" />

  - **支持文生图能力**：新增通过 /gen-image 触发文生图功能，生成图片支持一键引用与下载，无缝融入创作流程。

  <video src="https://cloud.video.taobao.com/vod/5F64QZlpEEY_S6vOT48-1x2ULJUbgNv4ePK4OnDHHpc.mp4" controls="controls" width="100%" />

  - **目标驱动支持最大上限配置**：设置中新增最大轮次上限配置，用户可根据任务复杂度自定义执行深度上限。

  {/* 图片/视频: Goal 支持最大上限配置 */}

  - **会话流内容支持添加到对话**：支持将会话流中的内容加入当前对话，补充上下文更加顺手，减少重复输入。

  {/* 图片/视频: 会话流内容支持 Add to Chat */}

  ### 优化

  - 优化文件树展示与操作体验，帮助用户更高效地浏览项目结构并定位文件。
  - 优化插件生效顺序与优先级逻辑，减少配置冲突，让插件组合使用更加可预期。
  - 优化撤销编辑操作展示逻辑，回退上下文与调整会话过程更加直观。
  - 优化编辑器视窗内的会话体验，支持在会话完成后触发 Fork 功能。
</Update>

<div id="1133-2026-07-11" />

<Update label="2026年07月11日" description="1.13.3">
  ### 优化与改进

  - 优化 MCP 和 Skill 加载逻辑
</Update>

<div id="1132-2026-07-09" />

<Update label="2026年07月09日" description="1.13.2">
  ### 优化与改进

  - 优化 Ultimate 级别模型效果
</Update>

<div id="1130-2026-07-08" />

<Update label="2026年07月08日" description="1.13.0">
  ### 浏览器可视化标注上线，Hook 增强、企业私有插件市场与 Workspace 多文件夹同步发布

  ### 特性

  - **浏览器可视化标注**：浏览器操作过程中支持直接选中元素、圈选标注，辅助页面可视化调试与调整。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/199/1783481034995_2e11b89c0e892a11.png" />

  - **Hook 能力全面升级**：新增 SessionStart、SessionEnd、SubagentStart、SubagentStop、Notification 五类事件；新增 Hook 异步唤醒能力（asyncRewake）；工具事件支持 if 条件匹配指定工具。

  - **企业私有插件市场**：支持浏览、安装和使用企业私有插件，实现企业内部插件的共享与分发。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/199/1783430326011_0a1d2c5a54693ba3.png" />

  - **Workspace 支持添加文件夹**：Quest 支持将多个文件夹添加到同一 Workspace，方便在一个工作区内灵活组织和管理多目录内容。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/199/1783478393849_0e6fde47b530d560.png" />

  ### 优化

  - 优化 Experts 任务派发策略，避免重复派发同名 Experts，并减少执行中任务的冲突。
  - 优化知识卡生成与检索效率，提升相关内容的组织与查找体验。
</Update>

<div id="1120-2026-07-03" />

<Update label="2026年07月03日" description="1.12.0">
  ### Fork 功能增强及体验优化

  ### 功能

  - **支持对话级 Fork**：在 Quest 任务中，可从任意一轮对话处发起 Fork，创建新的 Quest 任务分支并继续追问。

  <video src="https://cloud.video.taobao.com/vod/gwxKj3M8YFp45tblYfWJVNU4TT3iEcxxjKnM3THQNZw.mp4" controls="controls" width="100%" />

  ### 优化

  - 优化右边栏自动唤起时机，减少打断感，交互更流畅
  - 知识卡模块优化，提升信息承载力与内容组织效率
  - 记忆系统自进化能力增强，上下文理解更精准、长期记忆更持久
  - 优化记忆生命周期管理与多维追踪，个性化响应更连贯
  - 优化桌面端架构，提升兼容性与运行稳定性。
</Update>

<div id="1111-2026-06-30" />

<Update label="2026年06月30日" description="1.11.1">
  ### 插件市场管理与 Quest 体验优化

  ### 特性

  - **插件市场管理升级**：新增插件分类、下载量等详情展示，支持按用户级或项目级设置安装范围，并提供启用、禁用管理能力。同时支持创建和导入自定义插件，帮助用户更高效地发现、管理和使用插件。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/192/1782820850457_7d710032dcb825f0.png" />

  - **Quest Worktree 链路升级**：新增未提交变更处理与工作树清理能力，让任务分支管理更清晰、更可控。

  <video src="https://cloud.video.taobao.com/vod/9hbtg7jQW97hHwhFmK2yrcz9-VRprRqWAF5UDggDMMA.mp4" controls="controls" width="100%" />

  - **Quest 任务侧栏体验升级**：Quest任务侧栏新增分组、排序、显隐自定义组件，提升多任务查看和切换效率。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/192/1782731222990_85040a03eb1e2e0e.png" />

  - **将 Spec 设为目标执行**：生成 Spec 后，可直接将其设为目标发起执行。

  <img alt="AC0D97A4-ED2D-4D7A-9E0A-44ECEF822D03.png" src="https://download.qoder.com/assets/changelog/192/1782742096115_c0f1e2e58a2a422c.png" />

  ### 优化

  - 优化输入框超出字数上限时的交互，超出部分将自动转换为文件附件
  - 会话流支持更高效地折叠，冗长会话流
  - 优化触发同步时的压缩策略，减少额外开销并提升处理效率
  - 优化新会话首次发送消息的等待时间，提升首次交互响应速度
  - 优化 Remote SSH 网络代理路径，提升远程连接场景下的传输稳定性
</Update>

<div id="1103-2026-06-26" />

<Update label="2026年06月26日" description="1.10.3">
  ### 优化与改进

  - 优化 Goal 会话暂停后再次输入体验
</Update>

<div id="1102-2026-06-26" />

<Update label="2026年06月26日" description="1.10.2">
  ### Quest 视窗文件树交互优化

  ### 优化

  - 丰富文件树右键菜单操作能力，常用文件操作更集中
  - 支持拖拽等方式向文件树添加外部文件
  - 优化文件树整体样式，与编辑区风格保持统一
  - 优化手动引入文本文件的处理方式，避免内容截断与理解偏差
  - 优化知识卡导出结构，提升导出结果的清晰度与使用体验
  - 优化 Canvas 对项目配置的识别能力，提升代码理解与诊断准确性
</Update>

<div id="1101-2026-06-23" />

<Update label="2026年06月23日" description="1.10.1">
  ### 新增目标驱动与定时执行，让长程任务更可靠

  本次更新聚焦**长程任务的执行体验与效果提升**。

  你可以使用 **Spec** 组织执行计划，或通过**目标 (Goal)** 明确预期结果，再结合**定时任务**，将任务安排在合适的时间自动启动——无需在线等待，任务将按计划持续推进，并最终交付结果。

  配合今日上线的 **Off-Peak 折扣活动**，在非高峰时段执行长程任务可进一步降低 Credits 消耗。

  ### 特性

  - **目标 (Goal) 驱动任务执行**：支持在 Quest 视窗中设定目标，智能体将围绕目标持续执行，直至任务完成。

  <video src="https://cloud.video.taobao.com/vod/agWKxgFZuqyeScTlhWWlGW3S0d0jwcltnpHYE2gaDlA.mp4" controls="controls" width="100%" />

  - **单次定时任务**：在 Quest 视窗中，支持将目标（Goal）或 Spec 设置为单次定时任务，在指定时间自动启动执行。

  <video src="https://cloud.video.taobao.com/vod/XDcDcdSf19U67-m-u6Id-CpIJVjULvD6SaLxmthLKLY.mp4" controls="controls" width="100%" />

  - **支持插话（Steer）**：任务执行过程中可随时补充方向或修正要求，减少中断和重复开始。

  <img alt="steer.png" src="https://download.qoder.com/assets/changelog/183/1782146356743_aa70a2d751e75648.png" />

  - **完善产物 Review 到 Commit 的链路**：在 Quest 视窗中优化 diff、review、commit、push 等关键链路，让产物审阅与提交更顺畅。

  <img alt="diff.png" src="https://download.qoder.com/assets/changelog/183/1782146352345_d879a9c2875cede1.png" />

  ### 功能

  - **Experts 模式支持更多模型**：现已支持选择 Qwen3.7-Max 和 GLM-5.2。

  - **批注可直接加入上下文**：支持在 Spec、代码与 Diff 视图中针对具体内容添加批注，并将反馈直接交给智能体，帮助其准确理解修改要求。

  {/* 图片/视频: Spec / Markdown / Diff 支持批注加入上下文 */}

  ### 优化

  - 支持 Quest 视窗同一工作区内切换会话时可复用浏览器状态，减少重复打开与重新加载。
  - 优化 Quest 视窗 worktree 协作链路优化，支持 handoff 能力。
  - 支持 Quest 场景中直接预览 HTML 文件，查看页面效果更便捷。
  - 优化 Quest 视窗文件窗口默认空态新增文件树点击引导，帮助首次使用用户更快上手。
  - 增强命令、MCP、Web Search 等工具操作的记录能力，便于提升整体使用体验。
  - 优化远程控制开关配置更新方式，提升配置生效效率与稳定性。
</Update>

<div id="193-2026-06-20" />

<Update label="2026年06月20日" description="1.9.3">
  ### 知识引擎效果优化

  ### 优化

  - 新增知识卡片检索细分类别，优化知识卡片检索效果。
</Update>

<div id="192-2026-06-18" />

<Update label="2026年06月18日" description="1.9.2">
  ### 问题修复

  - 修复了 Quest 窗口可能导致的崩溃问题。
</Update>

<div id="191-2026-06-18" />

<Update label="2026年06月18日" description="1.9.1">
  ### Windows 端 Computer Use 能力上线

  ### 特性

  - **Computer Use 支持 Windows**：在 Windows 设备上支持 Computer Use 能力，让桌面自动化操作覆盖更多使用场景。

  <video src="https://cloud.video.taobao.com/vod/AKW9JM2KaK09EqyH3X3L5rv_pg1spxDC-v0_u-CMdtA.mp4" controls="controls" width="100%" />

  ### 优化

  - 优化知识卡类型支持能力，提升内容覆盖范围与信息组织灵活性；
  - 优化知识卡检索效果，提升结果相关性与命中效率；
  - 优化记忆检索效果，帮助更快获取更贴合上下文的信息；
</Update>

<div id="181-2026-06-17" />

<Update label="2026年06月17日" description="1.8.1">
  ### 问题修复

  - 修复代理配置重置导致的网络诊断错误
</Update>

<div id="180-2026-06-16" />

<Update label="2026年06月16日" description="1.8.0">
  ### RepoWiki 生成更可控， Quest Window 对话体验升级

  ### 特性

  - **RepoWiki 生成支持前置干预**：生成 RepoWiki 前可先指定分析范围与关注视角，支持对话交互式生成知识生成的计划文件，指导 RepoWiki 生成，支持人机结合的知识生成、修改和重写。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/177/1781615787660_76163e96e4724794.png" />

  - **Quest 支持无工作区会话**：无需预先打开工作区也可直接发起会话，适合快速提问与轻量任务。

  <video src="https://cloud.video.taobao.com/vod/g9yQqewoFY3waJvFTaV7oYVIpWspfFnS3PqlBrCoEuw.mp4" controls loop muted playsInline />

  - **Quest 任务支持快速定位对话**：Quest 视窗新增侧边定位能力，方便快速跳转到目标对话片段。

  <video src="https://cloud.video.taobao.com/vod/PuRKDlBovyOFz8knfCGcmQ3FYAtdf_OvjAL7QV1uaYU.mp4" controls loop muted playsInline />

  - **自定义模型**：个人版 BYOK 指定模型支持上下文与思考模式配置

  - **移动端支持 SSH Remote**：管理远程设备，协作操作更加灵活。

  ### 优化

  - 优化 Quest 视窗 Git 分支选择框，可一次查看更多分支名称。
  - 终端工具展示优化，交互过程更清晰。
  - 优化记忆智能体效果评估与追踪能力。
</Update>

<div id="171-2026-06-16" />

<Update label="2026年06月16日" description="1.7.1">
  ### Kimi-K2.7-Code 新增 Fast 模式

  ### 特性

  - Kimi-K2.7-Code 支持开启 Fast 模式，速度提升 6 倍，带来极致编程体验。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/202/1781592081348_1941a1641e058ff3.png" />
</Update>

<div id="170-2026-06-11" />

<Update label="2026年06月11日" description="1.7.0">
  ### 支持 SSH 连接复用，会话加载与知识检索能力优化

  ### 特性

  - 支持 SSH ControlMaster 连接复用，减少远程场景下的重复认证，提升连接效率

  ### 优化

  - 优化 Quest 视窗智能体模式下的会话加载，提升历史会话获取的完整性与使用稳定性。
  - 优化知识检索效果，提升检索效率与结果有效性，帮助用户更快找到所需内容。
</Update>

<div id="160-2026-06-04" />

<Update label="2026年06月04日" description="1.6.0">
  ### Quest 视窗支持移动端远程控制

  ### 特性

  - **Quest 视窗支持移动端接入**：用户可随时随地查看和处理任务，实现灵活便捷的远程操作。

  <img alt="darkenglish.png" src="https://download.qoder.com/assets/changelog/168/1780458304018_74f772588483ea28.png" />

  - **Quest 视窗新增模型分级选择**：智能体模式下的模型选择器新增性能、经济、轻量三档分级，按需选择不同能力与成本档位更直观。

  - **专家团与子智能体个性化配置能力提升**：内置专家智能体支持配置自定义提示词，让专家能力更贴合团队规范与个人使用习惯；创建自定义子智能体时也可按需配置模型，方便为不同任务选择更匹配的模型。

  ### 优化

  - 优化应用窗口快照功能使用引导，帮助你更快完成快捷操作设置。
  - 优化 Quest 视窗文件拖拽体验，支持将文件拖拽至更大范围的对话区域，上传更便捷。
  - 优化 Credits 用量面板，新增运营活动展示，直观呈现活动额度、已用次数与剩余可用量。
  - 优化知识检索效果，提升结果相关性与检索效率。
  - 优化本地索引清理机制，减少无效索引占用，提升本地资源利用效率。
  - 优化上报逻辑，减少同步过程中的卡顿情况，提升整体使用流畅度。
</Update>

<div id="152-2026-06-02" />

<Update label="2026年06月02日" description="1.5.2">
  ### 团队共享知识引擎正式发布，语音输入同步升级

  ### 特性

  - **团队共享知识引擎正式上线**
    - 用户记忆、RepoWiki、知识卡片三类知识统一纳入团队共享知识体系，集中管理、高效复用。
    - 对话框输入 /knowledge，可随时对知识内容进行修改、补充或重写。
    - 团队知识云端统一存储，成员协同维护，Agent 执行实时调用。 <img alt="image.png" src="https://download.qoder.com/assets/changelog/182/1780129566469_fe186b81c057c6c4.png" />

  - **语音输入支持智能润色**: 语音转文字后可自动优化口语化表达, 让输入内容更清晰、自然, 提升与智能体的对话质量。

  {/* 图片/视频: 语音输入支持智能润色 */}

  ### 优化

  - 优化 RepoWiki 与知识卡片在大型仓库下的生成与更新性能。
  - 优化了代码变更场景下的知识命中效率。
  - 优化 Quest 视窗中智能体模式的效果与体验。
  - 优化知识的使用流程, 降低补充项目背景信息的操作成本。
</Update>

<div id="140-2026-05-28" />

<Update label="2026年05月28日" description="1.4.0">
  ### 支持在 SSH Remote 中使用 Dev Container

  ### 特性

  - **支持在 SSH Remote 中使用 Dev Container**：在 SSH Remote 场景下新增 Dev Container 支持，同时支持 attach 到任意 Docker 容器，提升远程开发环境的灵活性与一致性。

  <img alt="image.png" src="https://download.qoder.com/assets/changelog/182/1780027017151_efa8a998c58ed7b3.png" />

  ### 优化

  - 应用窗口快照功能现已支持更多快捷键选项，可在 **设置 → 集成 → 应用窗口快照** 中配置。
  - 在 Quest 视窗的专家团模型选择器中新增配置引导入口，便于用户快速前往设置页完成子智能体配置。
  - 优化长历史会话处理体验，在超长上下文场景下保持更稳定、更流畅的交互表现。
</Update>

<div id="130-2026-05-26" />

<Update label="2026年05月26日" description="1.3.0">
  ### Quest 多任务体验升级，专家团模型可自定义

  ### 特性

  - **Quest 视窗支持自定义布局**：通过拖拽 Quest 任务，可将视窗拆分为多个窗格，便于并行处理多项任务，减少频繁切换。

  <video src="https://cloud.video.taobao.com/vod/PbX7YDHjbjNeHEHMci21OPejsZrMuUgBILrZsmTB7qQ.mp4" controls loop muted playsInline />

  - **新增「My Quests」任务看板**：支持一键查看全部 Quest 任务，并按状态集中展示任务进展，方便快速掌握当前工作情况。

  <video src="https://cloud.video.taobao.com/vod/uAecYqCXvXr0XSSovTFiZY3OWPUOMFyqZLm9qUWOEq8.mp4" controls loop muted playsInline />

  - **专家团支持自定义模型**：灵活配置专家团及子智能体所使用的模型，可切换内置模型或使用自定义模型，适配更多任务场景。

  <img alt="专家团模型支持自定义.png" src="https://download.qoder.com/assets/changelog/161/1779692941481_e8c9f95f586d90ae.png" />

  - **代码评审能力增强**：新增支持 /ultra review，提升代码评审的分析深度与建议质量，帮助你更快发现潜在问题并改进实现。

  {/* 图片/视频: Code Review Agent 评审能力增强 */}

  ### 优化

  - 优化会话流中卡片的预览展示效果，关键信息查看更清晰。
  - 优化知识引擎在生成前的检索与干预策略，提升回答相关性与命中效果。
  - 优化检索智能体的记忆写入逻辑，减少重复内容对对话结果的干扰。
  - 优化记忆智能体的意图识别、检索召回与反思效果，提升长期对话质量。
  - 优化会话存储能力，提升历史内容管理与会话承接体验。
</Update>

<div id="123-2026-05-23" />

<Update label="2026年05月23日" description="1.2.3">
  ### 新增应用窗口快照

  ### 特性

  - **双击捕获当前窗口**：双击 ⌘ Command 键，快速捕获当前最前面的应用窗口截图，并作为上下文提供给智能体，让它更快理解你正在查看的内容。目前仅支持 macOS。

  <video src="https://cloud.video.taobao.com/vod/mpjakuLPH7N8Q3pYf-2kbLSOQRWwwdEWZWgnDOrshrQ.mp4" controls loop muted playsInline />
</Update>

<div id="122-2026-05-21" />

<Update label="2026年05月21日" description="1.2.2">
  ### 体验优化

  - 知识引擎生成性能优化
</Update>

<div id="121-2026-05-21" />

<Update label="2026年05月21日" description="1.2.1">
  ### 新增支持 Computer Use 能力

  ### 特性

  - **Mac 端支持 Computer Use 能力**：完成授权后，Agent 可在 macOS 环境下调用计算机操作能力，并支持在后台操作 App，完成更复杂的自动化任务。

  <video src="https://cloud.video.taobao.com/vod/X49fm2SFvqjFNDnNDN7COrC6e5vpPfTlYg-RNuBqiZk.mp4" controls="controls" width="100%" />

  ### 优化

  - 放宽输入框拖拽文件类型限制，减少格式限制，操作更顺畅。
  - 优化多个 Hook 的执行方式，支持并发处理，提升整体响应效率。
  - 优化知识检索效果，帮助任务过程更精准地命中相关知识内容。
  - 优化 LSP 工具能力，支持三方包调用，提升代码检索与理解的完整性。
</Update>

<div id="111-2026-05-19" />

<Update label="2026年05月19日" description="1.1.1">
  ### 知识引擎优化，提升检索效果与使用体验

  ### 优化

  - 优化知识引擎整体能力，提升知识检索、理解与结果呈现体验；
  - 完善知识引擎发布后的细节打磨，提升日常使用中的稳定性与可用性；
  - 优化基于知识内容的回答质量，减少无关信息干扰，提升结果相关性。

  ### 修复

  - 修复 Markdown 预览可能出现的布局错位问题
</Update>

<div id="110-2026-05-16" />

<Update label="2026年05月16日" description="1.1.0">
  ### 模型选择器功能增强

  ### 特性

  - 模型选择器：支持调整 Context（上下文窗口）和 Thinking Effort（思考强度）参数。

  <img alt="image.png" src="https://img.alicdn.com/imgextra/i4/O1CN01YeCWME1TaKuGpswik_!!6000000002398-2-tps-1486-834.png" />

  ### 优化

  - 优化行为推荐生成策略，提升推荐准确性。
</Update>

<div id="101-2026-05-15" />

<Update label="2026年05月15日" description="1.0.1">
  ### Quest 模式支持 WSL 连接

  ### 特性

  - Quest 模式支持 WSL 连接

  ### 优化

  - Quest 模式代码审查性能优化

  ### 修复

  - 修复 Quest 模式默认开启勿扰模式问题
  - 修复编辑器 WebView 背景异常问题
  - 修复输入框上下文按钮偶现不展示问题
</Update>

<div id="100-2026-05-15" />

<Update label="2026年05月15日" description="1.0.0">
  ### Qoder 1.0 正式发布

  自 2025 年 8 月首个版本上线以来，Qoder 在 9 个月内完成了 60 余次正式发版，每一个版本都是一次对「AI 如何真正改变开发」的追问和回答。

  从最初的代码补全，到 Agentic Chat，到 Quest 模式，再到 Experts 专家团模式——我们始终在围绕一个趋势判断持续演进：AI 的角色正在发生根本性变化，从辅助开发者编写代码，走向替开发者交付完整的软件成果。
  Qoder 1.0，正是这一判断的里程碑式答卷。

  **Qoder 1.0，从 AI IDE 正式进化为智能体自主开发工作台。**

  <video src="https://cloud.video.taobao.com/vod/b_k3XWJTVAk5N6TjKZ-Gu9MJddu2Jto4SEg4Df_k33g.mp4" />

  ### 核心升级

  - **全新 Quest 独立视窗 & Editor 全面焕新**
    - Quest 从 IDE 内模式升级为独立窗口，成为 Agent First 工作范式的指挥台
    - Editor 视窗全面升级，带来更流畅的人机协同编码体验

  - **跨项目多任务并行**
    - 支持多个 Workspace 同时运行不同项目的 Agent 任务
    - 统一面板实时追踪全局动态，任务完成后自动生成交付清单

  - **团队共享知识引擎**
    - 将用户记忆、Repo Wiki、知识卡片三类知识统一纳入团队知识体系，集中管理与复用
    - 企业团队知识统一云端存储，支持成员共同维护与修正，并可由 Agent 在执行过程中持续调用。（邀请测试中）

  <video src="https://cloud.video.taobao.com/vod/fe_dDX8E5DRpwZlxTGf-KyvCHXZ7_bqCq4gKNoVojVw.mp4" />

  - **多智能体专家团协同**
    - 规划、调研、编码、审查、测试五类专家正式入驻 Quest，以流水线方式完成端到端交付
    - 支持自定义专家——配置领域知识、技能与工具，打造贴合业务场景的专属 Agent 团队

  <video src="https://cloud.video.taobao.com/vod/gdcBRrczYSLmp4_Rod1rmSwtAwTqNkBd2W_IVjwhAqM.mp4" />

  ### 其他特性

  - **知识管理**：在 Quest 中提供更集中的知识入口，帮助用户更高效地沉淀、组织和调用内容资产。

  - **Marketplace 入口上线**：新增 Marketplace 模块，方便用户发现、获取和管理更多扩展能力。

  - **新增 /Canvas 可视化生成能力**：支持通过 /canvas 触发生成可交互的 Canvas 视图，让内容整理、报告展示与分析更直观。

  <video src="https://cloud.video.taobao.com/vod/JwvIrbP1YLRncsOhhaC6eBQYXzP0gFnoESz7Nfa_wKE.mp4" />

  ### 优化

  - Settings 配置更集中，将常用设置统一收纳至配置中心，减少分散查找成本，提升个性化调整效率。
  - RepoWiki 新增更新策略设置，支持在设置中开启或关闭自动更新，让知识内容更新方式更符合个人偏好。
  - 优化客户端与服务端的重连链路，降低连接中断对连续使用体验的影响。
  - 提升会话与指令触发链路的稳定性，减少异常中断带来的操作打断。
  - 优化 Quest 配置中心的模块组织方式，核心能力入口更清晰。
</Update>

<div id="0180-2026-05-12" />

<Update label="2026年05月12日" description="0.18.0">
  ### 体验优化与稳定性提升

  - 优化子智能体在特定异常场景下的重试能力，提升任务执行的连续性与成功率。
  - 完成代码合并与能力对齐，提升整体功能一致性。
</Update>

<div id="0170-2026-05-07" />

<Update label="2026年05月07日" description="0.17.0">
  ### 体验优化

  - 优化 SearchAgent 效果
  - 优化会话流性能
</Update>

<div id="0161-2026-04-30" />

<Update label="2026年04月30日" description="0.16.1">
  ### 问题修复

  - 修复 Agent 连续编辑时，历史内容在编辑区中被重复标记为绿色 diff 高亮的问题。
</Update>

<div id="0160-2026-04-30" />

<Update label="2026年04月30日" description="0.16.0">
  ### Qoder 社区版正式发布

  Qoder 免费版现已升级为 社区版（Community Edition）。社区版将继续提供 Qoder 的核心能力，包括 代码补全、Agentic Chat、Quest 模式、RepoWiki 等，帮助开发者高效完成日常开发与协作。同时，社区版已开放 BYOK（Bring Your Own Key），支持用户接入自己的模型服务，实现更灵活的配置与使用。

  ### 新特性

  - **支持自定义模型接入（BYOK）**：社区版现已支持在客户端配置并使用自定义模型，满足更灵活的模型选择与接入需求。

  - **支持国内主流 MaaS 厂商**：当前已支持接入国内主流 MaaS 服务，包括：阿里云百炼、Kimi、深度求索、智谱、MiniMax。
</Update>

<div id="0151-2026-04-29" />

<Update label="2026年04月29日" description="0.15.1">
  ### 体验优化

  - 优化会话性能
</Update>

<div id="0150-2026-04-28" />

<Update label="2026年04月28日" description="0.15.0">
  ### 极致模型升级，能力全面跃迁

  ### 特性

  - **极致模型分级全面进化**：搭载最新顶级模型，在复杂任务推理、指令理解与视觉表现上实现全面跃升，[限时半价活动同步开启](https://docs.qoder.com/zh/events/ultimatediscount)。

  <img alt="image.png" src="https://img.alicdn.com/imgextra/i4/O1CN01T2kazN1OAABmhwgOF_!!6000000001664-0-tps-1800-900.jpg" />

  ### 优化

  - 超长会话体验优化，提升长时间对话场景下的流畅性与可用性。
  - Linux 环境兼容更低版本 glibc，扩大可运行环境覆盖范围。
  - 最大 MCP 服务连接数量限制放开，支持更灵活地接入和管理。
</Update>

<div id="0142-2026-04-24" />

<Update label="2026年04月24日" description="0.14.2">
  ### 体验优化

  - 微调 Agent 效果
</Update>

<div id="0141-2026-04-22" />

<Update label="2026年04月22日" description="0.14.1">
  ### 体验优化

  - 提升在网络不稳定时的稳定性与容错能力。
</Update>

<div id="0140-2026-04-21" />

<Update label="2026年04月21日" description="0.14.0">
  ### 对话回退体验优化与检索效率提升

  ### 特性

  - **对话回退操作更清晰**：优化 Revert 触发后的交互反馈，帮助用户更直观地理解回退范围与当前状态。

  <img alt="revert.jpg" src="https://download.qoder.com/assets/changelog/139/1776693209453_93a9c5dd543cd42c.jpg" />

  ### 优化

  - 优化搜索相关 Agent 的模型分流策略，提升检索类任务的稳定性与响应效果。
</Update>

<div id="0130-2026-04-14" />

<Update label="2026年04月14日" description="0.13.0">
  ### 行为推荐卡片上线及多项稳定性优化

  ### 特性

  - **新增行为推荐卡片**：根据当前使用场景智能提供下一步行为推荐建议，提升操作效率与使用体验。

  <img alt="行为推荐卡片.png" src="https://download.qoder.com/assets/changelog/132/1776141079368_128e1be3e0191e88.png" />

  ### 优化

  - 增加 Agent 执行循环检测，减少异常重复执行带来的中断与资源消耗
  - Search Agent 新增 Wiki 工具，支持在任务过程中接入更多知识检索来源
  - 优化超长思考场景下的处理策略，在极端情况下支持自动重试并引导继续执行，提升任务连续性
  - 减小安装包体积，提升下载、安装与更新解压速度；
</Update>

<div id="0123-2026-04-13" />

<Update label="2026年04月13日" description="0.12.3">
  ### 问题修复

  ### 修复

  - 修复了 Windows 系统下反复提示更新的问题。
</Update>

<div id="0122-2026-04-11" />

<Update label="2026年04月11日" description="0.12.2">
  ### 问题修复

  ### 修复

  - 修复偶发性服务连接失败问题
</Update>

<div id="0121-2026-04-08" />

<Update label="2026年04月08日" description="0.12.1">
  ### DevContainer 支持与插件进程隔离优化

  ### 特性

  - **新增 DevContainer 能力支持**：支持通过 DevContainer 方式准备开发环境，帮助团队更高效地获得一致的开发体验。

  {/* 图片/视频: 新增 DevContainer 能力支持 */}

  ### 优化

  - 优化内置 AI 编码相关插件的进程隔离能力，提升运行稳定性与整体体验。
</Update>

<div id="0111-2026-04-01" />

<Update label="2026年04月01日" description="0.11.1">
  ### 问题修复

  ### 修复

  - 修复 Windows 偶现卡顿问题;
</Update>

<div id="0110-2026-03-31" />

<Update label="2026年03月31日" description="0.11.0">
  ### 独立对话窗口，多任务体验升级

  ### 特性

  - **Agent 会话支持独立窗口打开**：支持将 Agent 会话以新窗口形式打开，便于在多会话并行场景下更高效地处理任务，进一步提升使用体验；

  <img alt="image" src="https://download.qoder.com/assets/0_11_0/image2_compressed.webp" />

  - **Quest 模式支持已发送消息二次编辑**：在 Quest 模式下，现已支持对已发送消息进行再次编辑，方便随时调整对话内容，提升交互灵活性；

  ### 优化

  - **Subagent 支持 MCP 调用**：Subagent 现已支持 MCP 调用，增强任务协同能力与扩展灵活性；
</Update>

<div id="0102-2026-03-26" />

<Update label="2026年03月26日" description="0.10.2">
  ### Experts 专家团模式正式开放

  ### 特性

  - **专家团模式新增 Auto 模型分级**：专家团模式下 Credits 消耗较"极致"分级降低 50%，高质量输出同时大幅降低使用成本；

  <img alt="image" src="https://download.qoder.com/assets/0_10_2/CE638892-3889-4351-9595-546D76D0F467_compressed.webp" />

  ### 模式亮点回顾

  - **多专家并行，高质量交付**：覆盖从方案设计、编码、质量检查全链路，实现 One-shot 直达工程级成果；
  - **自演进 AI 团队，越用越懂你**：持续学习你的代码风格，积累专属协作经验，进化你的专属团队；

  ### 优化

  - 专家团全景视图优化，协作过程更清晰，交互更流畅；
  - 专家团模式下终端执行逻辑优化，沙箱隔离静默运行，安全更省心；
</Update>

<div id="090-2026-03-24" />

<Update label="2026年03月24日" description="0.9.0">
  ### Quest 模式支持 Supabase 集成，导航交互增强；Experts 模式上线专家团全景查看；内置浏览器全面升级

  ### 特性

  - **Experts 模式新增专家团工作全景视图**：可实时展示每位专家的任务进展与执行过程，帮助用户清晰掌握复杂任务的整体推进情况；

  <video src="https://download.qoder.com/assets/0_9_0/ExpertsCanvas_compressed.mp4" loop muted playsInline />

  - **Quest 模式支持 Supabase 集成**：可授权与多个 Supabase 项目连接，数据库能力增强，在 IDE 端内预览数据库表结构；

  <img alt="image" src="https://download.qoder.com/assets/0_9_0/1.png" />

  - **Skill UI 动态界面生成能力上线**：Agent 执行 Skill 时可在对话中实时渲染交互式 HTML 组件，支持表单、图表、配置面板等富交互场景（首次使用时需要让 Agent 为对应 Skill 创建界面）；

  <video src="https://download.qoder.com/assets/0_9_0/skil-ui_compressed.mp4" loop muted playsInline />

  - **内置浏览器升级**：内置浏览器全面升级，支持 Browser Use、收藏夹、唤起调试面板等特性；

  <img alt="image" src="https://download.qoder.com/assets/0_9_0/4.webp" />

  - **Hook 支持**：IDE 和 JB 插件支持通过 Hook 机制在 Agent 执行流程的关键节点介入自定义逻辑，当前支持 **UserPromptSubmit**、**PreToolUse**、**PostToolUse**、**PostToolUseFailure**、**Stop** 五种事件；

  ### 优化

  - 优化额度信息展示，新增团队共享资源包相关说明，使用量与限额更清晰；
  - 优化 Quest 模式产物区导航栏及文件树层级及交互体验；

  <img alt="image" src="https://download.qoder.com/assets/0_9_0/2.png" />

  - 优化 Quest 模式在未打开项目时的体验，更易于查找历史任务；
  - 优化 Quest 模式对话流内问题卡片的体验；
</Update>

<div id="082-2026-03-18" />

<Update label="2026年03月18日" description="0.8.2">
  ### 体验优化

  - 优化了 Quest 处理大量代码变更时的性能表现。
  - 增强了跨会话场景下的对话上下文管理。
  - 改进了编辑器中 Next 预测的触发时机。
  - 完善了智能体文件操作的判断逻辑。
</Update>

<div id="081-2026-03-17" />

<Update label="2026年03月17日" description="0.8.1">
  ### 问题修复

  - 修复 Quest 定位文件时的偶发报错。
  - 修复专家模式下任务卡死问题。
  - 修复专家模式下终端无法启动交互会话的问题。
</Update>

<div id="080-2026-03-17" />

<Update label="2026年03月17日" description="0.8.0">
  ### Experts 专家团模式（Beta）全新发布

  ### 特性

  - **新增 Experts 专家团模式（Beta）**：全新的多智能体协作功能，专为解决复杂的开发任务而设计。您只需输入需求，系统将自动组建 AI 专家团队，协同完成从方案设计、编码实现、测试验证等全过程；
    - **多专家分工，并行协作**：Team Lead 统筹协调，将任务拆解分配给前端、后端、QA 等专家并行执行，全程跟进进度、汇总结果，确保交付质量。相比单智能体串行工作，更快更稳定，减少返工；
    - **自演进的 AI 团队，越用越懂你**：持续学习您的技术栈和代码风格沉淀专家技能 (Expert Skill) ，沉淀最佳任务拆解和协作方式为团队技能 (Team Skill) ；
    - **从「生成代码」到「交付结果」**：覆盖需求分析、方案设计、编码实现、测试用例、质量检查完整流程，交付可直接进入下一环节的高质量工程产物；

  <video src="https://download.qoder.com/assets/0_8_0/ExpertsV0.1_compressed.mp4" loop muted playsInline />

  - **Quest 模式产物区支持 "Add to chat" 精细修改**：选中部分内容，添加到对话；对代码文件和 Spec 文件都生效；
  - **Agent 模式支持 search agent**：进一步提升检索效果（目前针对极致模式生效）；

  ### 优化

  - Quest 模式优化任务列表排序，按最近对话倒序排列；
</Update>

<div id="071-2026-03-13" />

<Update label="2026年03月13日" description="0.7.1">
  ### 支持自定义模型

  - 支持配置自带密钥 (BYOK, Bring Your Own Key），可轻松接入阿里云百炼等模型提供商 Coding Plan

  <img alt="image" src="https://download.qoder.com/assets/0_7_0/byok.png" />
</Update>

<div id="061-2026-03-11" />

<Update label="2026年03月11日" description="0.6.1">
  ### 问题修复

  - 修复 Repo Wiki 语言混乱问题
  - 修复终端未等待长命令执行完成的问题
</Update>

<div id="060-2026-03-10" />

<Update label="2026年03月10日" description="0.6.0">
  ### Workspace 支持多仓库检索，VS Code内核升级，Windows 终端沙箱支持等

  ### 特性

  - **Agent 模式支持 Workspace 跨不同工程检索和文件编辑**；
  - **VS Code 内核升级至 1.106.3**；
  - **Agent 模式支持 Windows 终端沙箱**：Agent 执行的命令现已支持在安全沙箱中运行，有效隔离潜在风险操作（灰度中）；
  - **Quest 模式新增模型支持**：**Qwen-Coder-Qoder**、**Qwen3.5 Plus**
    - **Qwen-Coder-Qoder**：一款为提升 Qoder 端到端编程体验而打造的深度定制模型 了解更多；
    - **Qwen3.5 Plus**：阿里巴巴最新模型，实现推理能力、效率与多模态体验全面跃迁；

  <img alt="image" src="https://download.qoder.com/assets/0_6_0/8E958871-B11D-4862-8E1F-34AFE40D0756.png" />

  - **Repo wiki**
    - 核心体验升级：生成进度可视化、操作引导优化区分生成和更新、双向同步增加导入导出说明、增加自动导出能力；
    - 溯源更高效：关联 Git 的项目生成后自动展示 Commit ID、参考来源标注增加行号；
    - 新用户活动透出：展示剩余免费生成次数；

  <img alt="image" src="https://download.qoder.com/assets/0_6_0/wiki_compressed.png" />

  ### 优化

  - 输入框允许添加最多 20 个图片及 20 个文件；
  - **Quest 模式**文件树支持右键操作：添加到上下文、复制相对路径、在文件夹中打开；
  - 智能体模式下空工程对话交互优化；
</Update>

<div id="052-2026-03-05" />

<Update label="2026年03月05日" description="0.5.2">
  ### 问题修复

  - 修复 Quest 模式下出现的Agent繁忙异常等问题
</Update>

<div id="051-2026-03-04" />

<Update label="2026年03月04日" description="0.5.1">
  ### 新增 Code Review 智能体、技能可视化管理、Quest 模式支持模型选择及 Vercel 部署

  ### 特性

  - **支持 /Code Review:**  内置 Code Review 智能体，可通过 /Code Review 在会话内触发指定范围内的代码评审

  <video src="https://download.qoder.com/assets/0_5_1/Codereview_compressed.mp4" loop muted playsInline />

  - **技能、自定义智能体支持可视化管理**：提供面向技能、自定义智能体与指令的可视化管理界面，支持自动创建、导入等管理操作

  <img alt="image" src="https://download.qoder.com/assets/0_5_1/image_compressed.jpg" />

  - Quest 模式新增**GLM-5、Kimi-K2.5、Minimax-M2.5 模型**支持
    - GLM-5 模型支持: 智谱最新旗舰模型，擅长复杂系统工程与长程任务；
    - Kimi-K2.5: Kimi 最新模型，擅长多模态理解及复杂任务处理；
    - Minimax-M2.5 模型支持: MiniMax 最新模型，速度、性能与性价比兼备的 Agentic 模型

  <img alt="image" src="https://download.qoder.com/assets/0_5_1/402081_compressed.jpg" />

  - **Quest 模式支持 /vercel-deploy 便捷部署**：通过自动化流程将 Web 项目部署至 Vercel，涵盖 CLI 设置、OAuth 登录、构建与生产上线

  ### 优化

  - 优化 Credits 用尽后会话流中的引导
  - 自定义智能体配置项扩展，支持为其配置技能
  - 优化 Quest 模式产物区打开代码文件的体验
</Update>

<div id="047-2026-02-13" />

<Update label="2026年02月13日" description="0.4.7">
  ### 问题修复

  - 修复隐藏 LayoutControl 后 Quest 按钮不显示的问题
</Update>

<div id="046-2026-02-12" />

<Update label="2026年02月12日" description="0.4.6">
  ### 新增 GLM-5 及 Minimax-M2.5 模型支持、Quest 模式产物区及 Skills 能力优化

  ### 特性

  - 新增 GLM-5 模型支持: 智谱最新旗舰模型，擅长复杂系统工程与长程任务
    ![image.png](https://img.alicdn.com/imgextra/i1/O1CN01iDx8231U8gas8yTgV_!!6000000002473-2-tps-1282-632.png)
  - 新增 Minimax-M2.5 模型支持: MiniMax 最新模型，速度、性能与性价比兼备的 Agentic 模型
    ![image.png](https://img.alicdn.com/imgextra/i1/O1CN01O3sWbN24OYU7EqpIn_!!6000000007381-2-tps-1306-706.png)
  - Quest 模式增加文件树，提升当前项目中文件查阅能力，可便捷添加到上下文
  - Quest 模式支持通过对话唤起Vercel Skill，可快速部署应用上线
  - NEXT 支持读取剪贴板历史

  ### 优化

  - 自定义 Subagent 执行详情支持展开浮窗查看
  - 增强 Quest任务中Agent调用Skills能力
  - 优化 Quest 模式页面中新建任务、工具栏折叠的体验
  - 更新 Quest 模式首页案例内容
</Update>

<div id="045-2026-02-09" />

<Update label="2026年02月09日" description="0.4.5">
  ### 新增 Kimi-K2.5 模型支持

  - Kimi-K2.5: Kimi 最新模型，擅长多模态理解及复杂任务处理。
    ![image.png](https://img.alicdn.com/imgextra/i4/O1CN0102ybq01IpwbzUACz1_!!6000000000943-2-tps-1274-654.png)
</Update>

<div id="044-2026-02-06" />

<Update label="2026年02月06日" description="0.4.4">
  ### 问题修复

  - 修复了新用户注册后无法获得配额发放的问题
  - 修复了 Quest 面板的性能问题
</Update>

<div id="043-2026-02-05" />

<Update label="2026年02月05日" description="0.4.3">
  ### 问题修复

  - 修复上下文带图可能会导致 IDE 崩溃问题
  - 修复 Quest 切换至 Editor 模式可能导致编辑区不展示问题
</Update>

<div id="042-2026-02-04" />

<Update label="2026年02月04日" description="0.4.2">
  ### 支持 .agents/skills 目录

  ### 特性

  - 支持 .agents/skills 目录：现已支持从 .agents/skills 读取技能，遵循行业统一标准

  ### 修复

  - 修复偶现系统异常问题
  - 修复偶现编辑文件卡住问题
</Update>

<div id="041-2026-02-03" />

<Update label="2026年02月03日" description="0.4.1">
  ### 专为 Qoder 打造：全新 Qwen-Coder-Qoder 模型，端到端提升编码体验

  ### 特性

  - **引入 Qwen-Coder-Qoder 模型**：一款为提升 Qoder 端到端编程体验而打造的深度定制模型 [了解更多](https://qoder.com/blog/qwen-coder-qoder)

  <img alt="image" src="https://download.qoder.com/assets/0_4_1/qcq.png" />

  该模型基于 Qwen-Coder，并针对 Qoder Agent 框架、工具和场景进行了大规模强化学习。在我们的真实软件工程任务评测中，其任务 解决率已超越 Cursor Composer-1，尤其在 Windows 系统下的终端命令准确率方面高出 50%。

  - **新增内置技能**：内置 create-skill 和 create-agent 技能，以引导和简化用户创建技能和自定义 Agent

  <video src="https://download.qoder.com/assets/0_4_1/create-skills-0203-v1.mp4" loop muted playsInline />

  - **Quest产物区优化**：查看变更支持区分增量变更和全量变更

  ### 优化

  - **一键优化提示词**：优化对提示词内包含 @上下文场景的处理
  - **Credits 用量**：新增组织额度包使用量展示
  - **安装包优化**：体积更小、文件更精简、解压更快速
  - **登录稳定性优化**：提升登录稳定性（如升级后遇到登录、权限等问题，请尝试退出并重新登录）
</Update>

<div id="034-2026-01-29" />

<Update label="2026年01月29日" description="0.3.4">
  ### 问题修复

  - 修复 Quest 偶现重复循环问题
</Update>

<div id="033-2026-01-27" />

<Update label="2026年01月27日" description="0.3.3">
  ### 修复与改进

  - 修复 Quest spec 模式下偶现的 session is busy 问题
  - 修复 mac x64 下终端无法打开的问题
</Update>

<div id="032-2026-01-27" />

<Update label="2026年01月27日" description="0.3.2">
  ### 支持通过 / 唤起 Skills

  ### 特性

  - 支持通过 / 快速唤起并使用 skills

  <img alt="image" src="https://download.qoder.com/assets/0_3_2/skills-slash.png" />

  ### 优化

  - Credits 用量新增组织额度包使用量的展示

  <img alt="image" src="https://download.qoder.com/assets/0_3_2/credits.png" />
</Update>

<div id="031-2026-01-20" />

<Update label="2026年01月20日" description="0.3.1">
  ### Qoder v0.3.1 正式发布

  当前版本，我们发布了如下功能，并对之前发布的能力进行了优化升级，版本正式更新为 0.3.1：

  ### 特性

  - **多智能体并行会话**：支持多会话窗口并行运行，同时处理不同任务，显著提升多任务处理效率。

  <video src="https://cloud.video.taobao.com/vod/GkXFpMwbvFud1x1pubaES9iTb28zHg6oW4NBLtv6InM.mp4" autoPlay loop muted playsInline />

  - **语音输入功能**：新增语音输入，支持语音指令控制智能体，让 AI 对话更加便捷自然。

  <video src="https://cloud.video.taobao.com/vod/GG_QuUCIOQMEgqr2pijIr7SGUy3g6TOOXZKYseB2Sz8.mp4" autoPlay loop muted playsInline />

  - **自定义扩展能力再升级**：支持 [自定义Subagent](https://docs.qoder.com/zh/extensions/subagent) 和 [Skills](https://docs.qoder.com/zh/extensions/skills)，打造专属于您的智能工作流。

  ### 优化

  - **新增 Windows 系统级安装包**：适用于 Windows 多用户环境或需以管理员权限运行 Qoder 的场景
  - **会话流展示优化**：工具调用详情默认折叠显示

  ### 近期上线功能

  除了本次更新，近期还上线了以下功能：

  - **NEXT 品牌发布**：NES 产品能力全面升级，推出全新品牌 NEXT，从被动补全到主动预测，带来更强大的 AI 编程体验。
  - **Quest 模式升级**：全面升级自主编程体验，智能体具有自主学习和进化能力。
  - **Qoder Teams 发布**：团队版正式上线，提供 SSO 支持、隐私模式集中控制与集中计费能力，适合团队协作使用。
  - **浏览器智能体**：实现代码生成->自动化测试->自动化调试的端到端流程，同时覆盖自动化网页分析等场景。
  - **规划智能体**：AI 先规划后执行，通过人机协同的方式生成可落地的计划，让开发过程更可控透明。
  - **自定义指令**：支持自定义指令，快速调用常用指令，提升开发效率。
</Update>

<div id="0229-2026-01-13" />

<Update label="2026年01月13日" description="0.2.29">
  ### Quest 1.0 全新发布

  ### 特性

  - **Quest 1.0 全面升级自主编程体验**
    - **智能体自主能力升级：Agent自主完成高质量、端到端、可交付的结果，无需持续人工介入**
      - 顶尖模型加持：使用全球领先AI模型，一步到位的最优效果
      - 需求对齐机制：意图识别、需求澄清、共创Spec，执行前把任务交代清楚
      - 长程任务能力：大幅提升长时间持续执行能力，Agent监督任务运行完毕
      - 质量自主保障：集成结果验证能力，自主验证、修复交付物质量
      - 持续自主进化：不只是执行，更会主动进化。记住你的风格，持续学习新技术
      <video src="https://download.qoder.com/assets/0_2_29/quest_new.mp4" loop muted playsInline />
    - **支持更多应用场景：Quest对用户输入进行意图识别，自动路由最适配的能力**
      - Spec驱动开发：先对齐需求与约束，再执行并验收，确保结果清晰、可追溯
      - 从想法到产品：支持0-1创建网站和原型，集成顶尖视觉模型，大幅提升设计质量和可用性
    - **交互全面升级：全面提升可用性和体验**
      - 便捷模式切换：Quest入口从侧边栏移至顶部，Editor与Quest模式一键切换
      - 三栏式布局：任务列表 + 对话区 + 产物区，全新定义Quest产出物
      - 体验全面打磨：优化Quest各环节交互细节
        <video src="https://download.qoder.com/assets/0_2_29/quest_new2.mp4" loop muted playsInline />
  - **Agentic Chat：新增浏览器智能体与规划智能体**
    - **[浏览器控制](https://docs.qoder.com/zh/user-guide/chat/browser-agent)**：Agent可以控制浏览器，自动化采集页面代码，控制台日志和网络流量等数据，实现代码生成->自动化测试->自动化调试的端到端流程，同时覆盖自动化网页分析等场景，极大地提升前端工程效率。
      <video src="https://download.qoder.com/assets/0_2_29/browseragent.mp4" loop muted playsInline />
    - **[规划生成](https://docs.qoder.com/zh/user-guide/chat/plan-agent)**：在处理复杂任务时，用户可通过人机协同模式提前制定可落地的执行规划。可显著提升任务执行的效率，避免重复返工，增强Agent代码生成质量以及结果的高度可控性。
      <video src="https://download.qoder.com/assets/0_2_29/chat_plan.mp4" loop muted playsInline />
  - **Mac/Linux 终端沙箱**：Agent 执行的命令现已支持在安全沙箱中运行，有效隔离潜在风险操作

  ### 优化

  - **Agentic Chat**：Redo 功能支持恢复用户手动修改的代码
  - **NEXT**：Editor区域增加聚焦状态背景色，以增强补全可发现性
</Update>

<div id="0228-2026-01-06" />

<Update label="2026年01月06日" description="0.2.28">
  ### NES 全面升级为 NEXT

  ### 特性

  - **NES 核心能力升级：** 从被动补全到主动预测。支持跨文件点位预测、依赖自动引入等功能，从能力到交互体验全面升级

  <video src="https://download.qoder.com/assets/0_2_28/next_zh.mp4" loop muted playsInline />

  - **上下文选择优化：** 优化上下文菜单选项，支持添加图片、本地文件等，并且支持图片拖拽添加。从菜单中移除了@gitCommit、@codeChanges选项，Agent 现在可以自行收集上下文；同时优化上下文内容展示

  <img alt="image" src="https://download.qoder.com/assets/0_2_28/context-selection.png" />

  ### 优化

  - 新增 QODER\_AGENT 环境变量，用于在 Agent 执行时跳过 Shell 主题加载

  ### 修复

  - 修复部分情况下的卡顿问题
</Update>

<div id="0226-2025-12-29" />

<Update label="2025年12月29日" description="0.2.26">
  ### 修复

  - 修复某些情况下出现的网络请求超时问题
</Update>

<div id="0225-2025-12-26" />

<Update label="2025年12月26日" description="0.2.25">
  ### 修复与改进

  - 修复长会话中可能出现的卡顿问题
  - 优化对话框中“/”指令的输入体验
</Update>

<div id="0224-2025-12-23" />

<Update label="2025年12月23日" description="0.2.24">
  ### 优化与改进

  - 增强 NES 文件生效规则，支持排除 Notebook 文件
  - 优化 Commands 指令命名，支持下划线格式
  - 调整新发送消息的展示方式
</Update>

<div id="0223-2025-12-18" />

<Update label="2025年12月18日" description="0.2.23">
  ### 修复与改进

  - 修复并行文件编辑可能导致 Agent 卡住问题
  - 修复 NES 补全效果下降问题
</Update>

<div id="0221-2025-12-16" />

<Update label="2025年12月16日" description="0.2.21">
  ### 新增自定义指令与 NES 自动导入功能

  ### 特性

  - 自定义指令：将常用提示词或工作流封装为指令，在 Agent 中通过 / 一键调用，提升日常开发效率.[查看文档](https://docs.qoder.com/zh/user-guide/commands)

  <video src="https://download.qoder.com/assets/0_2_21/slash_command.mp4" loop muted playsInline />

  - NES 支持自动导入：基于 LSP 提供智能 import 补全能力

  <video src="https://download.qoder.com/assets/0_2_21/nes_import.mp4" loop muted playsInline />

  ### 优化

  - 支持通过 DeepLink 添加 MCP Server [查看文档](https://docs.qoder.com/zh/user-guide/deeplink)
  - Remote SSH 支持通过堡垒机连接远程服务器
  - 合并 Qoder 代理配置和编辑器代理配置

  ### 修复

  - 修复预览页面时偶现无法选中元素的问题
</Update>

<div id="0219-2025-12-02" />

<Update label="2025年12月02日" description="0.2.19">
  ### 全新「极致」模型登场，会话消息支持再次编辑及更多功能与体验优化

  ### 特性

  - 新增「极致」模型分级：提供专家级深度推理与思考能力，输出质量达到新高度
    ![ultimate model tier](https://download.qoder.com/assets/0_2_19/ultimate.png)
  - 会话消息支持再次编辑：会话流中已发送的消息支持直接编辑与重新提交，便于快速调整输入内容

  <video src="https://download.qoder.com/assets/0_2_19/editable-sent-messages.mp4" loop muted playsInline />

  - 兼容 AGENTS.md：当项目中存在 AGENTS.md 时，智能体将自动识别并加载文件内容
  - Repo Wiki 支持非 Git 仓库：可以为非 Git 管理的本地代码仓库生成 Repo Wiki
  - 新增 Deep Link 支持：支持通过 GitHub PR 中 [Qoder 评审](https://github.com/QoderAI/qoder-action) 评论的 "Fix in Qoder" 按钮，一键唤起 IDE 开启修复会话。

  <video src="https://download.qoder.com/assets/0_2_19/deeplink.mp4" loop muted playsInline />

  ### 优化

  - Remote SSH 扩展支持跳板机场景：现已支持通过跳板机连接远程服务器
  - Electron 升级至 37.7.0：从 34.5.1 升级至 37.7.0，解决 macOS 26 可能存在的卡顿问题
</Update>

<div id="0215-2025-11-18" />

<Update label="2025年11月18日" description="0.2.15">
  ### 支持一键网络诊断和 Windows SSH

  - 新增一键网络诊断功能，快速排查连接问题
  - NES 设置升级：新增按文件扩展名禁用、注释区关闭配置项，支持右下角快捷设置
  - 新增 Remote SSH 支持，可连接远程 Windows 设备
  - 优化 Diff View 视图内代码拒绝/采纳行为的撤销操作（Ctrl/Cmd+Z）
  - 优化前端语言代码库检索，提升检索效率
  - 修复若干已知问题
</Update>

<div id="0213-2025-11-18" />

<Update label="2025年11月18日" description="0.2.13">
  ### 任务完成时增加系统通知，优化终端命令解析

  - 任务完成时的系统通知：当 Agent、Quest、Repo Wiki 任务完成时，如果 Qoder 不在前台，则会调用系统通知提醒
  - 终端更加精准的拦截危险命令
  - 支持在出现下拉补全时同时展示 NES 补全
  - 会话输入框支持上下文和 Prompt 混合排布
  - 优化复制会话格式
  - 其他错误修复和改进
</Update>

<div id="0212-2025-11-18" />

<Update label="2025年11月18日" description="0.2.12">
  ### 增强代码检索，内置 Markdown Mermaid 预览插件

  - Search Codebase 支持 Repo Wiki 内容检索
  - Quest 支持同一个任务多次 Apply 代码改动
  - 内置 markdown mermaid 预览，支持 Quest Spec、Readme 等 Markdown 文件的 mermaid 预览
  - 问题上报支持更多信息上报
  - 其他错误修复和改进
</Update>

<div id="0210-2025-11-18" />

<Update label="2025年11月18日" description="0.2.10">
  ### NES 全面升级，Quest 支持 Worktree

  - NES 全面升级：预测推荐效果、性能及交互体验大幅提升
  - Quest Local 模式支持 Worktree：基于 Git Worktree 机制，实现 Quest Local 模式并发执异步执行多个编码任务且互不影响
  - 支持会话流异步压缩，大幅减少压缩耗时，提升对话连贯性
  - Repo Wiki Mermaid 支持全屏查看、放大缩小、一键复制等功能
  - 文件树支持右键将当前文件添加到对话上下文中
  - 其他错误修复和改进
</Update>

<div id="028-2025-11-18" />

<Update label="2025年11月18日" description="0.2.8">
  ### 支持模型选择器，Quest 支持更多上下文

  - 新增模型分级选择器，可根据不同任务场景选择所需分级模型
    - Auto：智能选择最合适的模型，平衡性能于成本
    - 极致性能：选用最优可用模型，优先确保极致输出质量
    - 经济高效：选择高性价比模型，有效节省 Credit，同时保持高质量输出
    - 基础轻量：基础模型可免费使用，高峰时段可能出现延迟
  - Quest 模式支持 MCP 服务及规则
  - 支持将 PDF、EXCEL、DOCX、Xmind 等文件添加到上下文
  - 支持会话流中对话的自动吸顶效果
  - 其他错误修复和改进
</Update>

<div id="026-2025-11-18" />

<Update label="2025年11月18日" description="0.2.6">
  ### 支持编辑记忆并优化 Python 开发体验

  1. 会话流中支持记忆引用的查看，并支持修改记忆内容
  2. Repo Wiki 支持内容生成效果反馈
  3. 默认内置 Python 语言服务、调试、环境环境管理插件，让您享受到开箱即用的 Python 研发体验
  4. 优化一键优化提示词，输入字符限制放大到 1000 字符
  5. 其他错误修复和改进
</Update>

<div id="025-2025-11-18" />

<Update label="2025年11月18日" description="0.2.5">
  ### 支持一键增强提示词

  - 支持一键增强提示词
  - 创建规则时增加输入引导
  - 修复 WSL 下规则使用的部分缺陷
  - 其他错误修复和改进
</Update>

<div id="024-2025-11-18" />

<Update label="2025年11月18日" description="0.2.4">
  ### Quest Mode 支持远程模式，支持 Github 仓库的异步长程任务

  - Quest Mode 支持远程模式，通过 链接 Github 仓库，在远程沙箱中异步执行任务
  - Repo Wiki 支持错误 Mermaid 的 AI 修复
  - 稳定性提升
  - 其他错误修复和改进
</Update>

<div id="022-2025-11-18" />

<Update label="2025年11月18日" description="0.2.2">
  ### 在 IDE 中查看订阅额度和资源包使用情况

  - 新增 Credits 用量表，可在 IDE 直观的看到订阅额度和资源包使用情况
  - 会话流中 mermaid 流程图支持一键全屏
  - 同一会话流中的终端工具支持复用，可继承上一个命令执行的终端环境
  - 修复多根工作区（Multi-root Workspaces）下无法使用 AI 生成 Git Commit Message 的问题
  - 修复偶现会话没有发出的问题
  - 其他错误修复和改进
</Update>

<div id="021-2025-11-18" />

<Update label="2025年11月18日" description="0.2.1">
  ### 可共享的 Repo Wiki 和更智能的上下文控制

  - Repo Wiki 支持共享，支持指定语言生成 Wiki 内容
  - 支持上下文窗口用量展示以及主动压缩能力
  - 支持通过开关控制 Agent 是否可以编辑工程外文件
  - 问题上报支持直接粘贴截图
  - 修复MacOS下SSH 连接远程 Ubuntu 20 ARM64 无法登录的问题
</Update>

<div id="0121-2025-11-18" />

<Update label="2025年11月18日" description="0.1.21">
  ### 更加聪明和高效的智能体

  - 通过新增代码提交，代码变更和图片三种上下文类型，丰富 Agent 对 Quest 模式的理解
  - 通过支持对智能会话中的会话生成标题总结，提升查找便捷性
  - 支持自定义 MCP 工具连接的超时时间
  - 优化了长时间对话的性能，确保流畅且响应迅速的体验
  - 优化终端交互，以实现更快、更可靠的命令执行
  - 优化规则内容为空，以及规则与记忆内容存在冲突时的处理
  - 其他错误修复和改进
</Update>

<div id="0120-2025-11-18" />

<Update label="2025年11月18日" description="0.1.20">
  ### 支持终端内容一键添加到聊天窗口

  - 支持终端内容一键添加到聊天窗口
  - 修复在 Agent 模式下不支持图片处理的问题
  - 优化了图像拖放体验
  - 优化文件编辑异常处理
  - 修复 WSL 中代码索引的问题
  - 其他错误修复和改进
</Update>

<div id="0117-2025-11-18" />

<Update label="2025年11月18日" description="0.1.17">
  ### 支持 Windows Linux 子系统 (WSL)

  1. 支持 Windows Linux 子系统 (WSL)
  2. 其他错误修复和改进
</Update>

<div id="0115-2025-11-18" />

<Update label="2025年11月18日" description="0.1.15">
  ### 你好，世界！

  嘿，我是 Qoder！很高兴认识你。作为一款具备自主行动能力的编程平台，我将全力协助你完成各种实际的软件开发任务。

  让我带你看看我们能一起创造哪些精彩的可能：

  - 智能代码建议：基于整个代码库上下文预测你的下一步操作，提供内联建议。只需按一下 Tab 键，就能无缝延续流畅、高效的编码节奏。
  - 提问模式：直接在你的 IDE 中解决编程难题。无需切换上下文，问题即刻得到解答，让你始终保持专注与高效。
  - 代理模式：通过自然对话进行编程协作。你在关键节点全程参与、掌控方向，而我将把你的想法一步步转化为现实。
  - 任务模式：我们将首先共同设计技术方案，随后你可以将具体实现交由我来独立完成。我会自主推进任务，并最终交付成果供你审阅。
  - 项目知识库：几分钟内快速掌握整个项目。一旦打开工程，我将自动生成架构说明、设计模式和模块逻辑的文档，助你迅速理解项目全貌。

  我配备了强大的内置工具和增强型上下文引擎，能够以极高的效率和精准度辅助你工作，真正成为懂你所想、知你所需的开发伙伴。

  让我们一起探索编程的未来，开启这段令人振奋的 AI 编程之旅吧！
</Update>
