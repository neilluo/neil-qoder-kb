# QoderWork 工作助手

<cite>
**本文档引用的文件**
- [awareness.md](file://raw/qoderwork/awareness.md)
- [connectors.md](file://raw/qoderwork/connectors.md)
- [skills.md](file://raw/qoderwork/skills.md)
- [qw-computer-use.md](file://wiki/qoderwork/concepts/qw-computer-use.md)
- [qw-im-channel.md](file://wiki/qoderwork/concepts/qw-im-channel.md)
- [qw-skill.md](file://wiki/qoderwork/entities/qw-skill.md)
- [qw-task.md](file://wiki/qoderwork/entities/qw-task.md)
- [qw-scheduled-task.md](file://wiki/qoderwork/concepts/qw-scheduled-task.md)
- [qw-quickstart.md](file://wiki/qoderwork/guides/qw-quickstart.md)
- [qw-vs-qoderwake.md](file://wiki/qoderwork/comparisons/qw-vs-qoderwake.md)
- [index.md](file://wiki/index.md)
- [AGENTS.md](file://AGENTS.md)
- [SKILL.md](file://SKILL.md)
</cite>

## 目录
1. [简介](#简介)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖关系分析](#依赖关系分析)
7. [性能考虑](#性能考虑)
8. [故障排查指南](#故障排查指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
QoderWork 是一款桌面端智能工作助手，以“任务”为核心交互单元，支持自然语言描述目标，由 AI 自主规划与执行，并交付真实可下载的本地产物文件。其能力覆盖计算机使用（桌面操控）、IM 频道集成、技能系统、连接器生态、意识机制与工作流自动化（定时任务），并提供与团队协作工具的对接方案，帮助知识工作者高效完成文档处理、数据分析、信息整理等非编程类工作。

## 项目结构
本仓库采用三层知识库架构（raw → wiki → SCHEMA），其中与 QoderWork 相关的知识主要分布在 wiki/qoderwork 目录中，包含概念、实体与指南；同时 raw/qoderwork 提供官方文档镜像。此外，AGENTS.md 与 SKILL.md 提供知识库维护与技能规范的参考。

```mermaid
graph TB
subgraph "知识库架构"
RAW["raw/qoderwork/*官方文档镜像"]
WIKI["wiki/qoderwork/*结构化知识"]
SCHEMA["SCHEMA.md维护规则"]
end
RAW --> WIKI
SCHEMA --> WIKI
subgraph "QoderWork 核心域"
TASK["任务与产物qw-task"]
SKILL["技能qw-skill"]
CONNECTOR["连接器browser/macOS/M365/集成市场"]
COMPUTER["电脑操控Computer Use"]
AWARN["意识Awareness"]
SCHEDULE["定时任务Scheduled Task"]
IM["IM 频道钉钉/飞书/微信/企业微信"]
end
WIKI --> TASK
WIKI --> SKILL
WIKI --> CONNECTOR
WIKI --> COMPUTER
WIKI --> AWARN
WIKI --> SCHEDULE
WIKI --> IM
```

**图表来源**
- [index.md:110-132](file://wiki/index.md#L110-L132)
- [qw-task.md:1-46](file://wiki/qoderwork/entities/qw-task.md#L1-L46)
- [qw-skill.md:1-45](file://wiki/qoderwork/entities/qw-skill.md#L1-L45)
- [connectors.md:1-29](file://raw/qoderwork/connectors.md#L1-L29)
- [qw-computer-use.md:1-46](file://wiki/qoderwork/concepts/qw-computer-use.md#L1-L46)
- [awareness.md:1-33](file://raw/qoderwork/awareness.md#L1-L33)
- [qw-scheduled-task.md:1-40](file://wiki/qoderwork/concepts/qw-scheduled-task.md#L1-L40)
- [qw-im-channel.md:1-39](file://wiki/qoderwork/concepts/qw-im-channel.md#L1-L39)

**章节来源**
- [index.md:1-132](file://wiki/index.md#L1-L132)
- [AGENTS.md:1-88](file://AGENTS.md#L1-L88)
- [SKILL.md:1-50](file://SKILL.md#L1-L50)

## 核心组件
- 任务与产物：以自然语言描述目标，AI 规划执行并产出本地文件，全程透明可控。
- 技能系统：通过 SKILL.md 封装可复用工作流，支持自动触发、快捷调用与 UI 组件嵌入。
- 连接器生态：内置浏览器、macOS 应用、Microsoft 365，以及集成市场对接钉钉/飞书/Notion 等。
- 电脑操控：基于截屏感知与鼠标键盘控制，实现无 API 桌面应用自动化。
- 意识机制：跨会话记忆与个性化，包含用户画像、长期/短期记忆与反思统计。
- 定时任务：本地调度的自动化执行，支持多种周期与结果推送至 IM。
- IM 频道：在 IM 中 @AI 执行任务并回传结果，支持多种消息类型与准入策略。

**章节来源**
- [qw-task.md:1-46](file://wiki/qoderwork/entities/qw-task.md#L1-L46)
- [qw-skill.md:1-45](file://wiki/qoderwork/entities/qw-skill.md#L1-L45)
- [connectors.md:1-29](file://raw/qoderwork/connectors.md#L1-L29)
- [qw-computer-use.md:1-46](file://wiki/qoderwork/concepts/qw-computer-use.md#L1-L46)
- [awareness.md:1-33](file://raw/qoderwork/awareness.md#L1-L33)
- [qw-scheduled-task.md:1-40](file://wiki/qoderwork/concepts/qw-scheduled-task.md#L1-L40)
- [qw-im-channel.md:1-39](file://wiki/qoderwork/concepts/qw-im-channel.md#L1-L39)

## 架构总览
QoderWork 的运行架构围绕“任务”展开：用户在界面或 IM 中提出需求，系统通过技能与连接器组合形成执行计划，必要时结合意识记忆与电脑操控完成复杂桌面流程，最终以本地产物交付。定时任务作为自动化入口，将“被动响应”转为“主动执行”。

```mermaid
graph TB
USER["用户/IM"]
DESKTOP["QoderWork 桌面端"]
TASK["任务引擎澄清→监控→产物"]
SK["技能系统SKILL.md"]
CONN["连接器浏览器/macOS/M365/集成市场"]
COMP["电脑操控截屏+鼠标键盘"]
AW["意识跨会话记忆"]
SCH["定时任务本地调度"]
OUT["本地产物文件"]
USER --> DESKTOP
DESKTOP --> TASK
TASK --> SK
TASK --> CONN
TASK --> COMP
TASK --> AW
SCH --> TASK
TASK --> OUT
```

**图表来源**
- [qw-task.md:9-36](file://wiki/qoderwork/entities/qw-task.md#L9-L36)
- [qw-skill.md:7-36](file://wiki/qoderwork/entities/qw-skill.md#L7-L36)
- [connectors.md:7-29](file://raw/qoderwork/connectors.md#L7-L29)
- [qw-computer-use.md:9-38](file://wiki/qoderwork/concepts/qw-computer-use.md#L9-L38)
- [awareness.md:3-25](file://raw/qoderwork/awareness.md#L3-L25)
- [qw-scheduled-task.md:9-30](file://wiki/qoderwork/concepts/qw-scheduled-task.md#L9-L30)

## 详细组件分析

### 任务与产物（Task）
- 创建流程：描述目标 → 选择工作台/模型 → 选择工作目录（可选）。
- 上下文入口：+ 菜单、@ 引用、/ 调用。
- 执行过程：左侧对话流展示思考与工具调用，右侧任务监控显示计划、工具与产物。
- 产物形态：真实本地文件，支持追加与迭代。

```mermaid
sequenceDiagram
participant U as "用户"
participant D as "QoderWork 桌面端"
participant T as "任务引擎"
participant S as "技能系统"
participant C as "连接器"
participant P as "产物"
U->>D : 输入任务描述
D->>T : 创建任务并进入澄清
T->>S : 匹配/调用技能
T->>C : 调用外部系统/工具
T->>T : 规划与执行
T->>P : 生成本地产物
T-->>U : 返回产物与进度
```

**图表来源**
- [qw-task.md:9-36](file://wiki/qoderwork/entities/qw-task.md#L9-L36)
- [qw-skill.md:24-36](file://wiki/qoderwork/entities/qw-skill.md#L24-L36)
- [connectors.md:17-29](file://raw/qoderwork/connectors.md#L17-L29)

**章节来源**
- [qw-task.md:1-46](file://wiki/qoderwork/entities/qw-task.md#L1-L46)

### 技能系统（Skill）
- 价值：固化需求与偏好、保证输出一致性、将个人经验转化为可复用资产。
- 获取方式：对话中搜索安装、技能广场、开源社区、手动上传。
- 使用方式：自动触发、/ 快捷调用、@ 添加上下文、对话中指名调用。
- 内置技能：docx/pdf/pptx/xlsx/find-skills/create-skill/plugin-creator 等。
- 管理与分享：文件系统操作与 24 小时有效分享链接。

```mermaid
flowchart TD
Start(["开始"]) --> Search["对话中搜索/浏览技能广场"]
Search --> Install["安装/上传 SKILL.md"]
Install --> AutoMatch{"需求匹配？"}
AutoMatch --> |是| Trigger["自动触发技能"]
AutoMatch --> |否| Manual["/ 快捷调用 或 @ 上下文"]
Trigger --> Exec["执行技能流程"]
Manual --> Exec
Exec --> Output["生成本地产物"]
Output --> End(["结束"])
```

**图表来源**
- [skills.md:11-38](file://raw/qoderwork/skills.md#L11-L38)
- [qw-skill.md:15-36](file://wiki/qoderwork/entities/qw-skill.md#L15-L36)

**章节来源**
- [skills.md:1-43](file://raw/qoderwork/skills.md#L1-L43)
- [qw-skill.md:1-45](file://wiki/qoderwork/entities/qw-skill.md#L1-L45)

### 连接器（Connectors）
- 内置能力：浏览器（Chromium 内核）、macOS 应用（日历/提醒事项/备忘录/邮件/通讯录）、Microsoft 365（Outlook/日历/待办/联系人/OneNote/OneDrive）。
- 集成市场：钉钉/飞书/Notion/Linear/Todoist/Canva/Supabase/Vercel/Neon/Slack/Figma/Google 日历/地图/LINE/企查查等，支持自定义 MCP 服务。
- 接入方式：浏览器连接器需安装扩展并确认连接成功；所有连接器默认关闭，需明确授权。

```mermaid
classDiagram
class Connectors {
+ "浏览器Chromium"
+ "macOS 应用"
+ "Microsoft 365"
+ "集成市场钉钉/飞书/..."
+ "自定义 MCP 服务"
}
class BrowserConnector {
+ "共享登录态"
+ "自然语言驱动"
+ "页面感知与交互"
+ "数据提取与整理"
+ "多标签页操作"
}
class macOSApps {
+ "日历/提醒事项/备忘录/邮件/通讯录"
}
class M365 {
+ "Outlook/日历/待办/联系人/OneNote/OneDrive"
}
Connectors <|-- BrowserConnector
Connectors <|-- macOSApps
Connectors <|-- M365
```

**图表来源**
- [connectors.md:5-29](file://raw/qoderwork/connectors.md#L5-L29)

**章节来源**
- [connectors.md:1-29](file://raw/qoderwork/connectors.md#L1-L29)

### 电脑操控（Computer Use）
- 能力：屏幕感知（截屏）、鼠标与键盘控制（点击/双击/拖拽/输入/快捷键）、后台执行、跨应用流程。
- 系统要求：macOS 14+，需授予辅助功能与屏幕录制权限。
- 执行策略：每次询问（默认）、自动执行、禁用。
- 限制与注意：无法完成 CAPTCHA/二步验证、相对慢、授予权限等同本人操作、部分操作不可撤销。

```mermaid
flowchart TD
A["开始收到桌面操控请求"] --> B["截屏感知界面"]
B --> C{"识别 UI 元素？"}
C --> |是| D["生成操作序列点击/输入/滚动"]
C --> |否| E["返回失败/提示人工干预"]
D --> F["执行鼠标/键盘操作"]
F --> G["二次截屏确认结果"]
G --> H["返回结果并等待下一步指令"]
```

**图表来源**
- [qw-computer-use.md:9-38](file://wiki/qoderwork/concepts/qw-computer-use.md#L9-L38)

**章节来源**
- [qw-computer-use.md:1-46](file://wiki/qoderwork/concepts/qw-computer-use.md#L1-L46)

### 意识机制（Awareness）
- 主开关：意识模式（跨会话记忆与技能进化）、自动记忆（用户画像与长短期记忆）。
- 信息组成：存储位置、协作风格（SOUL.md）、工作手册（AGENTS.md）、用户画像、长期记忆、短期记忆、索引、备份与恢复。
- 危险操作：重置协作风格、重置工作手册、清空记忆。

```mermaid
classDiagram
class Awareness {
+ "意识模式"
+ "自动记忆"
+ "记忆趋势图天/周/月"
+ "今日统计"
+ "近期动态"
}
class Storage {
+ "存储位置：~/qoderwork/awareness/main"
+ "索引：本地检索索引"
+ "备份与恢复：导出/导入"
}
class Knowledge {
+ "协作风格：SOUL.md"
+ "工作手册：AGENTS.md"
+ "用户画像：USER.md"
+ "长期记忆：MEMORY.md"
+ "短期记忆：memory/"
}
Awareness --> Storage
Awareness --> Knowledge
```

**图表来源**
- [awareness.md:3-31](file://raw/qoderwork/awareness.md#L3-L31)

**章节来源**
- [awareness.md:1-33](file://raw/qoderwork/awareness.md#L1-L33)
- [AGENTS.md:14-88](file://AGENTS.md#L14-L88)

### 定时任务（Scheduled Task）
- 工作原理：到点自动新建对话任务并按 Prompt 执行，结果保存在该对话中。
- 创建方式：对话中创建（推荐）、界面面板创建。
- 调度类型：不重复、间隔、每小时、每天、每周、每月。
- 与 IM 频道配合：可将结果推送到指定 IM 会话。

```mermaid
sequenceDiagram
participant U as "用户"
participant D as "QoderWork 桌面端"
participant SCH as "定时任务调度器"
participant T as "任务引擎"
participant IM as "IM 会话"
U->>D : 配置定时任务时间/内容
D->>SCH : 注册计划
SCH-->>T : 到点新建任务并执行
T-->>IM : 可选推送结果
T-->>U : 本地产物交付
```

**图表来源**
- [qw-scheduled-task.md:9-30](file://wiki/qoderwork/concepts/qw-scheduled-task.md#L9-L30)

**章节来源**
- [qw-scheduled-task.md:1-40](file://wiki/qoderwork/concepts/qw-scheduled-task.md#L1-L40)

### IM 频道（IM Channel）
- 支持平台：钉钉、飞书/Lark、微信、企业微信，扫码绑定或自动创建应用。
- 核心原则：哪里来的，回哪里去；每个会话在桌面端映射为独立窗口，上下文隔离。
- 支持消息类型：文本/图片/文件（PDF/Excel/PPT/Word/CSV/TXT）/语音/合并转发/图文组合。
- 准入策略：开放模式（所有人可直接对话）、配对模式（需经允许）。
- 与定时任务配合：定时任务结果可推送到 IM 会话。

```mermaid
sequenceDiagram
participant U as "用户IM"
participant IM as "IM 频道"
participant D as "QoderWork 桌面端"
participant T as "任务引擎"
U->>IM : @AI 发送任务
IM->>D : 转发至对应会话窗口
D->>T : 解析并执行任务
T-->>IM : 将结果回传至原会话
```

**图表来源**
- [qw-im-channel.md:7-29](file://wiki/qoderwork/concepts/qw-im-channel.md#L7-L29)

**章节来源**
- [qw-im-channel.md:1-39](file://wiki/qoderwork/concepts/qw-im-channel.md#L1-L39)

## 依赖关系分析
- 组件耦合：任务引擎依赖技能系统与连接器；电脑操控与意识机制作为增强能力按需启用；定时任务与 IM 频道提供外部触发与结果回传。
- 外部依赖：浏览器连接器依赖浏览器扩展；IM 频道依赖各平台的扫码绑定流程；集成市场依赖第三方 SaaS 的开放能力。
- 产品对比：QoderWork 更偏向个人工作助手，强调文件处理、数据分析与桌面自动化；QoderWake 更偏向团队协作与代码开发。

```mermaid
graph LR
TASK["任务引擎"] --> SK["技能系统"]
TASK --> CONN["连接器"]
TASK --> COMP["电脑操控"]
TASK --> AW["意识机制"]
SCH["定时任务"] --> TASK
IM["IM 频道"] --> TASK
QW["QoderWork"] --> TASK
QW --> SK
QW --> CONN
QW --> COMP
QW --> AW
QW --> SCH
QW --> IM
```

**图表来源**
- [index.md:110-132](file://wiki/index.md#L110-L132)
- [qw-vs-qoderwake.md:9-22](file://wiki/qoderwork/comparisons/qw-vs-qoderwake.md#L9-L22)

**章节来源**
- [index.md:110-132](file://wiki/index.md#L110-L132)
- [qw-vs-qoderwake.md:1-39](file://wiki/qoderwork/comparisons/qw-vs-qoderwake.md#L1-L39)

## 性能考虑
- 电脑操控相对慢，因为需要截屏分析与反馈校验；建议优先使用浏览器连接器处理网页场景。
- 授予权限即等同本人操作，需谨慎授权；建议最小权限原则与定期审计。
- 定时任务依赖系统唤醒，若电脑睡眠/关机会导致错过触发，可开启“保持系统唤醒”。
- 连接器默认关闭，避免不必要的权限暴露；仅在需要时授权。

## 故障排查指南
- 任务执行异常：检查技能匹配与连接器可用性；查看任务监控中的工具调用与产物生成情况。
- 电脑操控失败：确认 macOS 权限（辅助功能/屏幕录制）；避免 CAPTCHA/二步验证场景。
- IM 频道无响应：确认扫码绑定状态与准入策略；检查定时任务推送配置。
- 定时任务未触发：确认系统时区与唤醒设置；检查计划配置与日志。
- 意识数据丢失：使用备份与恢复功能导出/导入意识目录。

**章节来源**
- [qw-computer-use.md:33-38](file://wiki/qoderwork/concepts/qw-computer-use.md#L33-L38)
- [qw-scheduled-task.md:12-12](file://wiki/qoderwork/concepts/qw-scheduled-task.md#L12-L12)
- [awareness.md:27-31](file://raw/qoderwork/awareness.md#L27-L31)

## 结论
QoderWork 通过“任务—技能—连接器—意识—自动化”的闭环设计，将自然语言与本地桌面能力深度融合，既能满足个人日常办公的文件处理与信息整理需求，也能借助 IM 频道与定时任务实现团队协作与效率提升。对于需要跨应用自动化与桌面操控的场景，建议优先启用浏览器连接器与电脑操控，并结合意识机制沉淀最佳实践。

## 附录
- 快速开始：下载安装 → 登录 → 认识界面 → 跑通第一个任务。
- 与 QoderWake 对比：QoderWork 更适合非编程类工作与个人效率，QoderWake 更适合团队协作与代码开发。
- 知识库维护：遵循 SCHEMA 与 AGENTS 的三层架构与写入约定，确保 wiki 与 raw 的一致性。

**章节来源**
- [qw-quickstart.md:1-42](file://wiki/qoderwork/guides/qw-quickstart.md#L1-L42)
- [qw-vs-qoderwake.md:24-27](file://wiki/qoderwork/comparisons/qw-vs-qoderwake.md#L24-L27)
- [AGENTS.md:22-88](file://AGENTS.md#L22-L88)
- [SKILL.md:18-50](file://SKILL.md#L18-L50)