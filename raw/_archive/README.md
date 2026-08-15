# raw/_archive — 已下线源页面的历史快照

> 本目录存放**官网已下线（HTTP 404）**但仍被 wiki 页面引用的原始文档快照。

## 为什么保留而不删除

三层架构中 raw 层的职责是 **provenance（来源可追溯）**。某个官网页面下线时：

- 它承载的**知识**未必失效（可能只是被合并进其它页面，或文档收窄但产品能力仍在）
- 已有 wiki 页面的 `## 来源` 段引用了它，直接删除会让证据链断裂

因此策略是**归档而非删除**：文件移入本目录，wiki 中的引用路径同步改为
`raw/_archive/...`，并在引用处注明「源页已下线」及内容迁移去向。

## 与 sync-docs.sh 的关系

`scripts/sync-docs.sh` 的 orphan 检测会跳过本目录（`-not -path './_archive/*'`），
因此已归档文件不会被反复报告为 orphan。本目录内容**不再被自动同步刷新**，
永久停留在归档时的快照状态。

## 归档记录

### 2026-08-15 — 官网文档站重构

| 归档文件 | 下线原因 / 内容去向 |
|----------|---------------------|
| `qodercli/command.md` | 并入 `cli/commands.md` |
| `qodercli/quick-start.md` | 更名为 `cli/quickstart.md` |
| `qodercli/using-cli.md` | 拆分为 `cli/run-tasks.md` + `working-modes.md` + `interface.md` |
| `qoderdesktop/agent-mode.md` | 迁至 `user-guide/chat/agent.md` |
| `qoderdesktop/editor.md` | 拆分至 `user-guide/chat/*` + `next-edit-suggestion.md` + `inline-chat.md` |
| `qoderdesktop/hooks.md` | 迁至 `extensions/hooks.md` |
| `qoderdesktop/knowledge-engine.md` | 迁至 `user-guide/knowledge-engine/overview.md` |
| `qoderdesktop/quest.md` | 迁至 `user-guide/quest/overview.md` |
| `qoderdesktop/rules.md` | 迁至 `user-guide/rules.md` |
| `qoderwake/create-waker.md` | 并入 `qoderwake/manage-wakers.md` |
| `qoderwake/examples.md` | 内容改版，等效内容见 `qoderwake/best-practices.md` |
| `qoderwake/group-tasks.md` | 群组任务从顶层任务类型降级，并入 `conversation-tasks.md` |
| `qoderwork/awareness.md` | 官网改指 `qoderwork/memory.md`；**能力仍存在**，见 [[qw-awareness]] |
| `cloud-agents/outcomes.md` | 官网改版下线（实测 404）。Outcome 机制未消失，散入 `api/sessions/schemas.md` 的 `user.define_outcome` / `outcome_evaluations` 字段，见 [[outcome-rubric]] |

> 说明：`cloud-agents/outcomes.md` 曾在本轮同步中被直接删除，提交前审计发现
> 违反本目录的「归档而非删除」约定 —— 它是 [[outcome-rubric]] 最初的唯一依据，
> 删掉会让该页的证据链只能靠 git 考古还原。已从 git 历史恢复为快照。
