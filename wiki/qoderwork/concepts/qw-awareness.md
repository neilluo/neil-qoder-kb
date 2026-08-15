# Awareness（意识系统）

> QoderWork 的跨会话记忆与个性化系统——持续记录偏好和工作习惯，让每次新对话带着完整上下文。

## 概述

意识系统由两个主开关控制：意识模式（按定制风格工作 + 跨会话记忆）和自动记忆（自动维护画像与记忆 + 定期反思）。所有意识文件存储在 `~/qoderwork/awareness/main`。

> ⚠️ **本页是历史快照 / provenance 页；官方正典页现为 [[qw-memory]]**。官网 `/zh/qoderwork/awareness` 已于 2026-08 前下线（404），能力**未移除**而是改名/合并到「记忆（memory）」页面：现版 `introduction.md` 能力卡片仍列「**意识**」，链接目标已改为 `/zh/qoderwork/memory`。
>
> **2026-08-15 已用官方新文档 `raw/qoderwork/memory.md` 完成校验**：新页与本页 2026-06-28 快照的文件体系（`SOUL.md`/`AGENTS.md`/`USER.md`/`MEMORY.md`/`memory/`）、存储根 `~/qoderwork/awareness/main`、两个主开关、三项危险操作**逐条一致，零矛盾**——证据等级由 `[inferred]` 升级为 `[official-docs]`。官方新页还额外披露了「索引」与「备份与恢复」两项，已收录进正典页 [[qw-memory]]。本页保留为历史入口，记录官网页面下线迁移的完整 provenance。

## 详细内容

### 意识文件体系

> 下表来自 2026-06-28 快照，**已由官方新文档 `raw/qoderwork/memory.md` 逐条确认沿用**（2026-08-15）。 [official-docs]

| 文件 | 作用 | 维护者 |
|------|------|--------|
| SOUL.md | 协作风格：沟通和协作方式 | 用户定义 |
| AGENTS.md | 工作手册：工作规范和行为准则 | 用户定义 |
| USER.md | 用户画像：基本信息、偏好、习惯 | 自动维护 |
| MEMORY.md | 长期记忆：跨会话持久知识和结论 | 自动维护 |
| memory/ | 短期记忆：按天记录的对话摘要 | 自动维护 |

### 进化动态

- 记忆趋势图（天/周/月视角）
- 今日统计：审查次数、新增记忆、技能更新、反思次数
- 近期动态：时间倒序列出最新写入与反思记录

### 危险操作（不可恢复）

重置协作风格 / 重置工作手册 / 清空记忆。

### 现有页面的佐证

除 `introduction.md` 的能力卡片外，以下现版官方页面间接佐证了跨会话上下文能力仍在：

| 佐证 | 出处 |
|------|------|
| 「历史任务保存在本地设备，不会跨设备同步」 | `quick-start.md` [official-docs] 2026-08-15 |
| 每个 IM 会话在桌面端映射为独立会话窗口，**上下文完全隔离** | `im-channels.md` [official-docs] 2026-08-15 |

> 注意第二条：IM 会话之间上下文隔离，与「跨会话记忆」并不矛盾 —— 隔离的是**对话上下文**，意识系统持久化的是**偏好与长期结论**。

### 与 CLI 记忆系统的对比

- **QoderWork**：面向非编程场景，`SOUL.md` + `AGENTS.md` + `USER.md` + `MEMORY.md`
- **QoderCLI**：面向开发场景，`AGENTS.md` + 自动记忆双轨

## 交叉引用

- [[qw-memory]] — **官方正典页**：本页历史快照的现行对应页，含「索引」「备份与恢复」等新增条目
- [[qw-task]] — 意识系统让任务执行带着历史上下文
- [[qw-skill]] — 技能进化依赖意识系统的反思能力
- [[qw-quickstart]] — 历史任务本地保存、不跨设备同步
- [[qw-im-channel]] — IM 会话上下文隔离与意识持久化的关系
- [[waker-memory]] — QoderWake 的记忆系统（个人/项目两层）是服务端等价物
- [[cli-memory-system]] — CLI 的记忆系统是开发场景的等价物

## 来源

- raw/_archive/qoderwork/awareness.md（**源页已于 2026-08 前下线，返回 404**；provenance 保留，勿删） [official-docs] 2026-06-28
- raw/qoderwork/memory.md（**官方新文档，2026-08-15 完成校验并升级证据等级**；文件体系逐条一致，正典化到 [[qw-memory]]） [official-docs] 2026-08-15
- raw/qoderwork/introduction.md（能力卡片仍列「意识」，链接已改指 `/zh/qoderwork/memory`，证实能力未移除） [official-docs] 2026-08-15
- raw/qoderwork/im-channels.md（会话上下文隔离表述） [official-docs] 2026-08-15
