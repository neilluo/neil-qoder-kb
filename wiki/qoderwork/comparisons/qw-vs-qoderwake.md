# QoderWork vs QoderWake

> 两款桌面端 AI 产品的定位对比：个人工作助手 vs 本机部署的数字员工团队。

## 概述

QoderWork 和 QoderWake 都可以在本机运行，但服务对象不同：QoderWork 是**一个人**的智能工作助手，任务由人发起、结果回到人手上；QoderWake 是**一支数字员工团队**，Waker 有角色与身份，可被编排、被 IM 群聊触达、长期在后台值守。

2026-08 两边文档都有较大更新，本页对比结论已按当前 `raw/` 快照重新校准。

## 详细内容

### 能力对比

| 维度 | QoderWork | QoderWake |
|------|-----------|-----------|
| **定位** | 桌面端智能工作助手 | 本机部署数字员工团队 |
| **目标用户** | 任何知识工作者 | 开发者 / 技术团队 / 需要长期值守场景的团队 |
| **核心场景** | 文件处理 / 数据分析 / 文档创作 / 信息整理 | 代码开发 / 自动化任务 / 群聊答疑与客服 |
| **任务模型** | 单任务对话（澄清 → 执行 → 产物），完整生命周期见 [[qw-task-lifecycle]] | 对话任务 / 自动任务 / **WakerFlow**（多阶段多角色编排） |
| **工作台（垂类产物形态）** | **四个工作台**：通用 / 设计 / 幻灯片（Beta）/ 写作（Beta）——各自带专用画布、关卡式前置流程与导出管道（[[qw-workbench]]） | **无**。产物形态由 Waker 角色与 Skill 决定，无内置设计/幻灯片/写作画布 |
| **模型选择** | 任务内可随时切五个档位，**不丢上下文**（[[qw-model]]） | 按 Waker 配置模型 |
| **记忆系统** | 意识系统（`SOUL.md` + `AGENTS.md` + `USER.md` + `MEMORY.md`，官方正典页 [[qw-memory]]，含索引与备份恢复） | Waker 记忆（自动沉淀 / 手动 / 系统整理）+ 知识库 Notebook |
| **扩展机制** | 技能 + 连接器 + 专家套件（[[qw-expert-kit]]）+ Hooks（[[qw-hooks]]） | Skill + 连接器（含 MCP）+ IM 渠道 |
| **协同模式** | 个人为主，IM 频道分发 | 多 Waker 编排（WakerFlow）+ 专家协助回环 |
| **桌面操控** | Computer Use（截屏 + 鼠标键盘，见 [[qw-computer-use]]） | 不直接操控桌面 |
| **定时调度** | 本地定时任务，**电脑需保持唤醒**、错过不补执行 | 自动任务（定时 / 事件触发，本机常驻服务调度） |
| **IM 集成** | 7 个平台，个人身份接入（见 [[qw-im-channel]]） | 有 IM 渠道 + **会话配对审批**，机器人身份接入 |
| **访问方式** | 桌面 App 窗口 | 本机 Web 控制台（`qoderwake portal`）+ CLI |

### 两处此前的结论已修正

| 旧结论 | 现状 | 依据 |
|--------|------|------|
| QoderWake 的第三种任务类型是「群组任务」 | 第三种已是 **WakerFlow**（工作流编排）；群组协作的概念被 WakerFlow 的多阶段编排取代 | `raw/qoderwake/overview.md`、`raw/qoderwake/wakerflow.md` [official-docs] 2026-08-15 |
| QoderWake「不直接集成 IM」 | **不成立**。QoderWake 主导航即有「IM」入口，支持配置渠道与**会话配对**；钉钉群聊机器人（Stream 模式）是官方重点示范路径，还有「群聊答疑专员」模板 | `raw/qoderwake/overview.md:24`、`manage-wakers.md`、`skills-and-integrations.md` [official-docs] 2026-08-15 |

### IM 集成的关键差异（两边都有，但语义不同）

| | QoderWork | QoderWake |
|---|---|---|
| 接入身份 | 个人账号 / Bot，消息回到发起人所在会话 | 机器人身份（钉钉 AppKey/AppSecret），代表某个 Waker |
| 平台覆盖 | 钉钉、飞书、企业微信、微信、Teams、**Slack**、**WhatsApp** | 钉钉、阿里钉（以官方文档枚举为准，少于 QoderWork） |
| 准入控制 | 频道级准入策略 + 开关 / 移除配置 | **配对审批**（渠道 → 会话逐一配对），可控制接入范围 |
| 典型用法 | 手机上远程指挥桌面任务（`/bind`） | 群聊答疑 / 客服值守，专家在群内纠错并回写知识 |

> 两者对 IM 的用法方向相反：QoderWork 是「**人在 IM 里指挥自己的电脑**」，QoderWake 是「**数字员工在 IM 里服务一群人**」。这是选型时比平台数量更重要的判据。 [inferred]

> 两产品都有 **Hooks** 但异构：QoderWork 只有 `command` handler + 仅用户级 `~/.qoderwork/settings.json`（无环境变量注入、无 `if`/`async`）；详细与 Qoder CLI / Desktop 的 Hook 对照矩阵见 [[qw-hooks]]。QoderWake 侧以 IM 渠道与自动任务为主，文档未列 Hook 体系。

### 工作台：QoderWork 最硬的差异化能力

工作台是 QoderWake 完全没有对应物的一层：它把「面向某类产物的完整生产线」做进了产品，而不是交给提示词或 Skill 自行组装。

| 工作台 | 自带的不可替代部分 | 产物与导出 |
| :--- | :--- | :--- |
| **设计** | 161 个风格参考库、Design Plan 契约面板（`.design.json`）、Nudge 微调控件 | HTML 设计文件，可一键**交付给 Qoder** 继续工程实现 |
| **幻灯片** | 35 个内置模版、大纲硬关卡、版式标签体系、三项后处理审查 | **PPTX / PDF / HTML** 三种导出 + 放映 |
| **写作** | Document 工作区、每轮迭代可回溯版本、人工编辑后 Agent 接着写 | `outputs/*.md`，导出仅 PDF |

选型含义：如果你的交付物本身就是**设计稿 / 幻灯片 / 长文档**，QoderWork 有现成的生产线；如果你要的是**持续值守与多角色编排**，工作台帮不上忙。 [inferred]

### 选型建议

- **选 QoderWork**：日常文件整理、文档创作、数据分析、跨应用自动化、需要操控本机 GUI、非编程工作，且使用者就是本人；**交付物是设计稿 / 幻灯片 / 长文档时尤其如此**（工作台是开箱即用的生产线）。
- **选 QoderWake**：需要长期值守（群聊答疑、客服）、需要多角色多阶段编排、需要给"员工"设定角色与权限边界、偏重代码生成与 bug 修复。
- **两者都不排斥**：QoderWork 面向"我自己的效率"，QoderWake 面向"一支可复用的团队产能"，可以并存。

## 交叉引用
- [[qw-task]] — QoderWork 的任务模型
- [[qw-workbench]] — 四个工作台体系（QoderWake 无对应物）
- [[qw-task-lifecycle]] — 单任务对话的完整生命周期
- [[qw-model]] — 任务内可切换的五个模型档位
- [[waker]] — QoderWake 的数字员工
- [[task-types]] — QoderWake 的任务类型（对话 / 自动 / WakerFlow）
- [[waker-flow]] — 取代原「群组任务」的编排能力
- [[qw-awareness]] — QoderWork 的记忆系统
- [[qw-memory]] — QoderWork 的记忆系统（官方正典页）
- [[qw-expert-kit]] — QoderWork 的专家套件（岗位级能力打包）
- [[qw-hooks]] — QoderWork 的 Hook 体系及与 CLI / Desktop 的差异
- [[waker-memory]] — QoderWake 的记忆系统
- [[qw-im-channel]] — QoderWork 的 7 平台 IM 接入
- [[qw-computer-use]] — QoderWork 独有的桌面操控能力

## 来源
- raw/qoderwork/introduction.md [official-docs] 2026-08-15
- raw/qoderwork/im-channels.md [official-docs] 2026-08-15
- raw/qoderwork/design.md [official-docs] 2026-08-15 — 设计工作台的能力与导出形态
- raw/qoderwork/slides.md [official-docs] 2026-08-15 — 幻灯片工作台的能力与导出形态
- raw/qoderwork/writing.md [official-docs] 2026-08-15 — 写作工作台的能力与导出形态
- raw/qoderwork/models.md（任务内切换模型不丢上下文） [official-docs] 2026-08-15
- raw/qoderwake/overview.md [official-docs] 2026-08-15
- raw/qoderwake/wakerflow.md [official-docs] 2026-08-15
- raw/qoderwake/manage-wakers.md、skills-and-integrations.md [official-docs] 2026-08-15
- QoderWake 侧 IM 平台完整清单未在官方文档中集中枚举，此处仅列文档中出现过的钉钉/阿里钉，**待澄清**
