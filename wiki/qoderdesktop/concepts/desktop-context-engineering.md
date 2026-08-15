# Qoder Desktop 上下文工程

> 上下文引用（@）、智能上下文控制（Compact）、提示词优化与代码库索引四件套，决定 Agent 到底"看到"了什么，是回答质量与 Credits 成本的共同上游。

## 概述

上下文工程要解决三个问题：**放什么进来**（@ 引用、规则注入、附件）、**放不下时怎么办**（200K 窗口 + Compact Chat 智能总结）、**Agent 自己找得到吗**（增量嵌入索引 + 忽略规则）。加上"输入写得好不好"（优化输入），构成 Desktop 的完整上下文链路。索引配置同时也是 CPU/内存占用的主要调节旋钮。

## 详细内容

### 上下文引用（@）

| 类型 | 用途 |
|------|------|
| `@file` | 引用单个文件 |
| `@folder` | 引用整个目录 |
| `@attachments` | 引用附件（外部文档/图片） |
| `@rule` | 手动引入指定规则，见 [[desktop-rules]] |

- **附件支持格式**：`md`、`xmind`、`xlsx`、`docx`、`pdf`、`jpg`、`png`。（图片类依赖多模态，Lite 档不支持，见 [[desktop-model-system]]。）
- **规则的注入方式**：被引入的规则**嵌入每一次模型调用的系统提示**，不是一次性附加 —— 因此规则体量直接持续占用窗口预算。
- **Add to Chat（`⌘L`）**：在编辑器里选中代码后一键送入会话。
- **推荐列表**：输入 `@` 时默认推荐 = 当前文件 + 最近打开的 2 个文件。

### 智能上下文控制（Smart Context Control）

- 默认会话**上下文窗口 200K**（模型侧可选 200K / 400K / 1M）。
- 接近上限时 **Compact Chat** 对历史对话做智能总结压缩，保留结论、丢弃冗余过程，使长会话可持续。
- **两种禁用情形**（此时无法手动压缩）：
  1. 对话尚处早期（内容太少，压缩无意义）；
  2. AI 正在生成中。
- 长会话仍应警惕信息漂移：Better Harness 的详情报告会把 **>45 分钟的长会话标记为待复核**，见 [[desktop-better-harness]]。

### 优化输入（Optimize Prompt）

输入框右侧的「优化输入」按钮会把你的粗略描述重写为结构化提示词，通常包含**目标、约束、实现指导**三部分。改写结果**可继续编辑、可撤销**，因此适合当作"提示词草稿生成器"而非黑盒替换。

### 代码库索引（Indexing）

Qoder 对代码库做**自动增量嵌入索引**，为搜索与上下文检索提供基础。

| 项目 | 数值 / 规则 |
|------|------------|
| 索引文件上限 | **最多 100,000 个文件** |
| 自动更新默认开启阈值 | **< 10,000 文件**自动开启；更大的仓库需**手动启用** |
| 忽略来源 | `.gitignore` + `.qoderignore` + 自定义模式 |
| 自定义模式示例 | `config.json`、`dist/`、`*.log`、`**/logs`、`!app/`（`!` 为反否定） |
| 排查某文件为何被忽略 | `git check-ignore -v [file]` |
| 数据边界 | **不存储源代码**（只存嵌入向量） |

⚠️ **实践要点**：大仓索引期 CPU / 内存占用会显著升高，把无需索引的目录写进项目根 `.qoderignore`（语法同 `.gitignore`），**编辑后必须重启 Qoder IDE** 才生效。见 [[desktop-troubleshooting]]。

### 与知识层的分工

索引 ≠ 知识。三者是不同层次：

| 层 | 产物 | 生命周期 |
|----|------|---------|
| 索引 | 嵌入向量（不存源码） | 随文件变更增量更新 |
| Repo Wiki / 知识卡片 | 结构化文档（`.qoder/repowiki`） | 按 commit 追踪、可人工保护 |
| Memory | 跨会话偏好与经验 | 长期累积，见 [[desktop-memory]] |

### 优化上下文成本的操作清单

1. 用 `@file` / `@folder` 精确引用，而不是让 Agent 全仓乱翻。
2. 规则文件保持精简（上限 100,000 字符，但它每轮都注入系统提示）。
3. 长会话主动 Compact，或从关键节点 Fork 新会话（见 [[desktop-scheduled-tasks]]）。
4. 超长上下文任务换 1M 窗口模型（如 MiniMax-M3，0.2×）而不是硬塞进 200K。
5. `.qoderignore` 排掉 `dist/`、`node_modules`、日志目录，既降索引成本也降检索噪声。

### Desktop 与 CLI 的差异边界

`.qoderignore`、`.gitignore` 与 `.qoder/` 目录布局是 IDE 与 CLI 共用的项目级约定。Desktop 特有的是**图形化上下文入口**：`@` 推荐列表、Add to Chat（`⌘L`）、优化输入按钮、附件拖入、索引进度与开关面板。CLI 侧的上下文与记忆机制见 [[cli-memory-system]]。

## 交叉引用

- [[desktop-model-system]] — 上下文窗口档位（200K/400K/1M）与思考强度
- [[desktop-rules]] — `@rule` 引入的规则如何注入系统提示与 100,000 字符上限
- [[desktop-knowledge-engine]] — Repo Wiki / 知识卡片与索引的分层关系
- [[desktop-memory]] — 跨会话记忆，索引之上的长期知识层
- [[desktop-better-harness]] — 长会话（>45 分钟）待复核信号
- [[desktop-troubleshooting]] — 索引导致的 CPU/内存占用与 `.qoderignore` 处置
- [[desktop-scheduled-tasks]] — 用 Fork 而非编辑旧消息来控制上下文分叉
- [[cli-memory-system]] — CLI 侧上下文与记忆

## 来源

- raw/qoderdesktop/user-guide/chat/context.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/chat/smart-context-control.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/context/optimize-prompt.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/indexing.md [official-docs] 2026-08-15
- raw/qoderdesktop/troubleshooting/common-issue.md [official-docs] 2026-08-15
