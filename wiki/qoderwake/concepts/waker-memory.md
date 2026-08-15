# Waker Memory（记忆系统）

> Waker 的长期记忆机制——跨会话保存稳定职责、偏好、规则和项目经验，分个人/项目两层，带时间线与版本回滚。

## 概述

每个 Waker 拥有独立的长期记忆系统，用于**跨会话**保存稳定职责、偏好、规则和项目经验。记忆分为**个人记忆**和**项目记忆**两个层次，支持浏览、搜索、编辑、时间线追溯和版本回滚。

> **一次性要求和临时限制应写在当前任务中，不要写入记忆**——写进记忆会污染之后所有会话。内容存放位置决策见 [[waker-best-practices]]。

## 详细内容

### 记忆层次与作用范围

| 层级 | 生效范围 | 适合记录 |
|------|----------|----------|
| **个人记忆** | 当前 Waker 的不同会话和项目 | 职责、稳定偏好和通用规则 |
| **项目记忆** | 指定项目 | 项目结构、约定和交付规范 |

> ⚠️ **不要把项目特例写入个人记忆**。系统可能自动归纳记忆，但**重要规则仍需人工检查**。

### 记忆来源

| 来源 | 说明 |
|------|------|
| **自动沉淀** | 对话过程中员工认为值得记住的信息自动写入 |
| **手动写入** | 用户进入记忆页直接编辑 |
| **系统整理** | 定期由系统帮员工梳理和去重 |

### 查看与定位

Waker 详情 →「记忆」，包含「**记忆概览**」和「**全部记忆**」两个视图，可通过搜索框、分类卡片或项目下拉框定位。在「全部记忆」中可确认当前是个人范围还是项目范围。

新 Waker 尚未产生有效会话时页面可能显示“暂无内容”。编辑项目记忆前需核对项目名称和状态；初始化失败时点「**重试初始化**」。不再使用的项目可归档，**归档前确认后续任务不再依赖它**。

### 编辑记忆

1. 在分类卡片中找到目标分类
2. 点「编辑」，用**简短、明确的 Markdown** 修改并保存
3. 到「记忆时间线」确认出现手动编辑记录，再**用新对话验证**

跨分类调整时使用「编辑完整记忆」，普通修改优先编辑单个分类。**出现内容冲突提示时，先载入最新内容并比较差异，不要直接覆盖。**

### 记忆时间线与版本回滚

**追溯变更**：切到「记忆时间线」→ 按时间和来源筛选 → 打开记录查看范围、分类和变更内容。Waker 突然遵循错误规则时，**先查找最近的新增或更新记录**。

**回滚历史版本**：记忆页 →「版本管理」→ 选择版本并查看完整内容及差异 → **核对作用范围**后点「回滚」→ 返回当前版本检查内容并用新对话验证。

官方时间线与版本管理能力与逆向发现的 `memory_timeline_events` 表及 `memory snapshot/versions/diff/rollback` 命令一一对应，**该部分逆向结论已获官方佐证**。 [official-docs]

### 定期维护

定期删除**一次性要求、过期约定、未经确认的结论和重复规则**；检查个人/项目范围是否正确。

> ⚠️ **密码、Token 和客户隐私不得写入记忆。**

**验收方式**：新开一条对话，提出能明确检验该规则的问题。**不要只根据记忆页面显示内容判断实际使用效果。**

### 异常排查

| 现象 | 处理方法 |
|------|----------|
| 新 Waker 没有记忆 | 先完成有效会话等待自动归纳；必要时手动添加稳定规则 |
| 项目记忆一直初始化中 | 刷新页面；确认项目仍存在；失败时点「重试初始化」 |
| 没遵循某条规则 | 确认规则所在范围；检查是否与**更具体的规则冲突**；新开会话验证 |
| 遵循了过时规则 | 概览搜索关键词 → 查看时间线来源 → 编辑或回滚 |
| 保存时发生冲突 | 载入最新内容并比较差异，**不要盲目覆盖** |
| 回滚后看似没变化 | 确认个人/项目作用范围，并刷新当前版本 |

### ❗ 存储位置：记忆是否仅存本地？ [disputed]

这是本页唯一存在争议的结论，**两种说法并列保留**：

| 说法 | 依据 | 评估 |
|------|------|------|
| **A：记忆存在本地，不上传云端** | 2026-06-28 快照的 `manage-wakers.md` 明确写有这句话 | ⚠️ **2026-08 版官方文档已删除该表述**；新增的 `memory.md` 完全未提及存储位置 |
| **B：存在网络记忆同步的可能** | 逆向发现 feature-config 开关 `client.memory.network.enable`（网络记忆同步） | 该 key 未在本地配置文件中出现，可能为服务端远程下发 [inferred] |

**可确定的部分**：记忆的 Markdown 文件和 sqlite 时间线确实**存在于本机** `~/.qoderwake/`。官方在 [[waker-settings]] 中只明确声明了“**认证凭据、Token 和密钥**仍保留在本机”，并未将这一保证扩展到记忆内容。

**结论**：本地持有已证实；“不上传云端”在现版文档中**已失去官方背书**，属于待官方重新确认的事项。涉及合规审查时不应直接引用 A。

### 其他存储特性

- **持久化**：跨会话保持，Waker 重启后仍在
- **越用越懂**：记忆不断沉淀，员工越来越了解用户习惯和项目上下文

## 深层实现（逆向分析）

### 存储架构

记忆数据通过多层存储：
- **Markdown 文件**：`~/.qoderwake/data/workers/<agent-id>/.qoder/memory/` — Agent 运行时读写的记忆文本
- **时间线事件**：`~/.qoderwake/data/store/qoderwake.sqlite` 中的 `memory_timeline_events` 表 — 记录记忆变更的审计日志
- **RAG 索引**（非记忆本身）：`~/.qoderwake/data/workers/<agent-id>/.qoder/indexes/agent.sqlite` — 代码/文件的向量索引库（chunks + embeddings）

### 内置 MCP 服务

记忆系统通过内置 MCP `qoderwake_memory` 暴露给 Agent：

| MCP 工具 | 功能 |
|----------|------|
| memory_search | 搜索记忆 |
| memory_add | 添加记忆 |
| memory_update | 更新记忆 |
| memory_remove | 删除记忆 |

MCP 端点：`http://127.0.0.1:19820/api/internal/builtin-mcp/qoderwake_memory/sse`
认证：`x-qoderwake-builtin-mcp-token` header

### 记忆分层

| scope | target | 说明 |
|-------|--------|------|
| agent | long_term | 员工全局长期记忆 |
| agent | daily | 每日工作总结 |
| agent | topic | 主题级记忆 |
| project | long_term | 项目级长期记忆 |
| project | daily | 项目每日总结 |

优先级：project > agent（项目记忆优先于个人记忆）。官方仅区分了 person/project 两层和它们的生效范围，**`daily` / `topic` 等细分 target 以及优先级规则官方未提及**，保持 [reverse-engineering]。

### 运维命令

```bash
qoderwake memory show <waker-id>                  # 查看记忆
qoderwake memory dream <waker-id>                 # 梦境复盘（知识整理）
qoderwake memory snapshot <waker-id>              # 创建快照
qoderwake memory versions <waker-id>              # 版本历史
qoderwake memory diff <v1> <v2>                   # 版本对比
qoderwake memory rollback <waker-id> <version>    # 回滚到指定版本
qoderwake memory export <waker-id>                # 导出
qoderwake memory import <waker-id> <file>         # 导入
```

> `versions` / `diff` / `rollback` 对应官方「版本管理」页的能力，**功能存在已获官方佐证**；但官方文档只描述 Web Console 操作，**`memory` 子命令本身仍为逆向发现**。 [reverse-engineering]

### 自动化维护

Daemon 内置两个记忆相关 Cron 任务：
- **每天 02:00**：`qoderwake-agent-profile-summary-<agent-id>` — 按 Agent 注册，自动总结该 Agent 画像（`AgentProfileSummarizer` 组件）
- **每天 03:00**：`qoderwake-memory-daily-maintenance` (cron: `0 3 * * *`) — 全局记忆整理、去重、过期清理

### feature-config 相关开关

> ⚠️ 以下 key 从二进制字符串分析推断，本地 `~/.qoderwake/config/feature-config.json` 中未实际出现（可能为服务端远程下发）。标注为 [inferred]。

| Key | 说明 | 验证状态 |
|-----|------|----------|
| client.memory.network.enable | 网络记忆同步 | [inferred]，**与上方 [disputed] 条目相关** |
| client.memory.skill.save.enable | Skill 执行记忆保存 | [inferred] |
| client.memory.task.summary.experience.extract.enable | 任务经验提取 | [inferred] |

### Hook 集成

记忆系统通过两个 Hook 节点集成到工作流：
- **SessionStart**：加载相关记忆到 context
- **PostCompact**（async）：压缩后将重要信息沉淀为长期记忆

## 交叉引用

- [[waker]] — 记忆系统的宿主实体
- [[memory-store]] — Cloud Agents 中的持久记忆仓库（云端方案）
- [[waker-config-guide]] — 记忆配置实践
- [[cloud-agents-vs-qoderwake]] — 本地记忆 vs 云端 Memory Store 对比
- [[qmind-knowledge]] — QMind 知识引擎（与记忆系统互补）
- [[waker-hook-lifecycle]] — 记忆 Hook 在生命周期中的位置
- [[waker-data-model]] — 底层数据库结构
- [[waker-best-practices]] — 什么该写记忆、什么不该
- [[waker-troubleshooting]] — 记忆异常的完整排查路径
- [[waker-settings]] — 官方对本机凭据保留的表述
- [[cli-memory-system]] — QoderCLI 的记忆系统（对比参考）

## 来源

- raw/qoderwake/memory.md（两层记忆、时间线、版本管理、异常排查） [official-docs] 2026-08-15
- raw/qoderwake/best-practices.md（内容存放位置） [official-docs] 2026-08-15
- raw/qoderwake/settings.md（凭据保留本机的表述） [official-docs] 2026-08-15
- raw/qoderwake/manage-wakers.md（**2026-08 版已删除“记忆不上传云端”表述**） [official-docs] 2026-06-28 / 2026-08-15
- ~/.qoderwake/data/workers/<id>/.qoder-plugin/.mcp.json [reverse-engineering] 2026-06-30
- ~/.qoderwake/data/workers/<id>/.qoder-plugin/hooks/hooks.json [reverse-engineering] 2026-06-30
- ~/.qoderwake/config/feature-config.json [reverse-engineering] 2026-06-30
