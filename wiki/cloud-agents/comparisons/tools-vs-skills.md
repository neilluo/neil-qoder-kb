# 工具 vs 技能

> Tools 与 Skills 都扩展 [[agent]] 能力，但层次不同：Tools 是"能做什么"（可调用的原子操作），Skills 是"怎么做得专业"（领域知识与流程）。

## 概述

[[tools]] 与 [[skill]] 都挂在 [[agent]] 上扩展能力，但层次不同：Tools 决定 Agent「能做什么」（运行时可调用的原子操作，受 `permission_policy` 管控），Skills 决定「怎么做得专业」（打包成 zip 的领域流程知识，本身不执行动作）。高质量 Agent 通常两者兼备，且都遵循「显式传入即整体覆盖」的更新语义。

## 一句话区别

| 维度 | [[tools]]（工具） | [[skill]]（技能） |
|------|------------------|-------------------|
| 本质 | 运行时可调用的操作能力 | 结构化指令与流程知识（.zip 含 SKILL.md） |
| 形态 | Agent `tools` 数组配置 | 上传 zip，Agent `skills` 数组绑定 |
| 类型 | 内置工具集 `agent_toolset_20260401`、Browser Use `browser_toolset_20260714`（Beta）、MCP、custom | `source` 为 `custom`（自建）/ `qoder`（官方） |
| 是否执行动作 | 是（内置/MCP 平台执行，custom 客户端执行） | 否（只提供做法指引，仍靠工具执行动作） |
| 权限控制 | 有（`permission_policy` allow/ask/deny；Browser Use 不支持逐条设置权限） | 无（不直接执行） |
| 激活方式 | 模型按需调用 | 模型按任务内容按需参考 |
| 版本 | 工具集带日期后缀（`_20260401` / `_20260714`） | `POST /skills/{id}/versions` 追加版本；绑定可不传 `version`（跟随最新）或钉住某个版本号 |

## 何时用哪个

- **只需操作能力**（读写文件、跑命令、联网、调外部 API）→ 配 [[tools]]
- **需要标准化专业流程**（代码审查步骤、报告模板、避坑清单）→ 建 [[skill]]
- **两者组合**：Skill 描述"如何审查代码"，Tools 提供 `Read`/`Grep`/`Bash` 去执行——典型高质量 Agent 同时具备

## 与 system 提示词的关系

`system` 对所有任务生效（通用人设/约束）；Skill 是按需激活的专业模块。三者叠加：system（是谁）+ skills（怎么做专业活）+ tools（能动手做什么）。

## 两者的共同坑（2026-08-15）

- **都是整体覆盖语义**：更新 Agent 时显式传 `tools` 或 `skills` 会**整体替换**，必须一次传全集（并带 `version` 做 OCC，见 [[occ-versioning]]）。
- **包体上限**：Skill zip 与解压后各自 ≤ 50 MB（超限 413）；Forward Mode 下 `file` 解码后 ≤ 50 MiB。

## 交叉引用

- [[tools]] — 内置/MCP/自定义工具与权限
- [[skill]] — 技能包格式与绑定；[[agent]] — 两者的配置载体
- [[permission-model]] — 工具权限；[[occ-versioning]] — 更新 Agent 的乐观并发
- [[cli-tool-mcp]] — QoderCLI 的 MCP 对照

## 来源

- raw/cloud-agents/tools.md [official-docs] 2026-08-15
- raw/cloud-agents/skills.md [official-docs] 2026-08-15
- raw/cloud-agents/api/agents/schemas.md [official-docs] 2026-08-15
- raw/cloud-agents/api/skills/schemas.md [official-docs] 2026-08-15
