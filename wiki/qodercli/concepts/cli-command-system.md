# CLI Command System — 命令系统

> Qoder CLI 的斜杠命令体系：官方 `slash-reference` 列 9 组约 69 条命令，本地 1.0.16 实测识别 47 条。本页并列两份清单并标出仍未对齐的条目。

## 概述

命令通过 `/` 前缀触发，分三类执行模式：

- **TUI 命令**：弹出交互界面，仅交互模式可用
- **Skill 命令**：加载 bundled skill，支持 headless（`-p`）
- **自定义命令**：用户编写的 `.md` 文件，注册为 prompt 命令

官方现已提供完整清单页 `slash-reference.md`（2026-08 迁移到 `zh/cli/*` 后新增）。本页保留 2026-06-28 在 `qoder 1.0.16` 上的实测结论，并与官方清单做逐项对账——因为两份清单**互有对方没有的条目**，任何一份单独看都不完整。

**实测方法**：`echo "/<cmd>" | qoder --permission-mode bypass_permissions 2>&1` [verified-by-api]

> 命令名是 `qoder`。早期页面中的 `qodercli` 是 npm 包名（`@qoder-ai/qodercli`），不是可执行文件名。见 [[cli-glossary]]。

## 详细内容

### 官方清单 vs 实测清单：总量对账

| 维度 | 官方 `slash-reference` [official-docs] | 本地实测 1.0.16 [verified-by-api] |
| --- | --- | --- |
| 组织方式 | 9 个功能分组 | 3 类执行模式 |
| 命令条数（不含别名） | ~69 | 47（TUI 27 + Skill 8 + 框架支持待安装 12） |
| 别名标注 | 有（`/config`、`/bg`、`/signin` 等） | 有（`/bg`、`/checkpoint`、`/cost` 等） |
| 条件性可用说明 | 有（功能开关 / 管理员权限 / 地区） | 无 |

两份清单条数差异的主因不是能力差异，而是**统计口径**：官方把 `/debug` `/verify` `/simplify` 等内置 Skill 也计入斜杠命令，且包含了实测环境未安装的条目；实测则把"框架识别但 Skill 未安装"单列一类。

### 逐项对账：官方有、实测标记为"未识别"的 3 条

原实测结论把这 3 条列为「未识别的 Claude Code 命令」并给出猜测替代。官方清单已明确它们**全部存在且是独立命令**，猜测的替代关系不成立。

| 命令 | 原实测结论 [verified-by-api] 2026-06-28 | 官方清单 [official-docs] 2026-08-15 | 判定 |
| --- | --- | --- | --- |
| `/workflows` | 未识别，猜测被 `/tasks` 覆盖 | **存在**，工作模式组，别名 `/workflow-tasks`，打开动态工作流任务面板；`/tasks` 会一并列出工作流任务但**不是**同一命令 | 实测结论已被推翻，猜测的替代关系不成立 |
| `/clear` | 未识别，猜测被 `/compact` 覆盖 | **存在**，会话组，清空对话历史并开启新会话。语义与 `/compact`（压缩保留摘要）**完全不同** | 实测结论已被推翻 |
| `/effort` | 未识别，猜测被 `/model` 内含 | **存在**，模型与推理组，调整思考深度；不传参数时打开模型参数面板 | 实测结论已被推翻；面板确实由 `/model` 一族共用，猜测方向部分正确 |

三条命令在实测时未被识别，最可能的解释是 1.0.16 尚未发布这些命令或受功能开关控制（官方注明 `/workflows` 属于**需功能开关**的条件性命令）。

### 逐项对账：实测有、官方清单未收录的条目 [disputed]

以下命令在 `qoder 1.0.16` 实测中被识别（TUI 响应或 Skill activated），但在**当前 raw 全集中零匹配**（含 `slash-reference.md`）：

| 命令 | 实测类别 | 实测结果 | raw 全集匹配 |
| --- | --- | --- | --- |
| `/btw` | TUI | 快速侧面提问界面 | 无 |
| `/security-review` | Skill | Skill activated | 无（官方改为 `/security-scan` + `/security-settings`） |
| `/deep-research` | Skill | Skill activated | 仅 `workflows.md` 提到 `deep-research` **动态工作流**，未作为斜杠命令列出 |
| `/doctor` | 框架支持待安装 | 识别 | 无 |
| `/fork` | 框架支持待安装 | 识别 | 无（官方对应 `--fork-session` 启动参数与 `/branch`） |
| `/advisor` | 框架支持待安装 | 识别 | 无 |
| `/code-review` | 框架支持待安装 | 识别 | 无（官方对应 `/review`） |
| `/cd` | 框架支持待安装 | 识别 | 无 |
| `/focus` | 框架支持待安装 | 识别 | 无 |
| `/recap` | 框架支持待安装 | 识别 | 无 |
| `/teleport` | 框架支持待安装 | 识别 | 无（官方对应 `--teleport` 启动参数） |
| `/schedule` | 框架支持待安装 | 识别 | `slash-reference.md` **未列**；仅在正文中被 `/loop` 相关页提及"定时任务"概念 |

别名层面同样存在实测独有项，官方未标注：`/exit`（官方只列 `/quit`）、`/cost` `/stats`（官方只列 `/usage`）、`/allowed-tools`（官方只列 `/permissions`）、`/checkpoint` `/undo`（官方只列 `/rewind`）、`/rc`（官方只列 `/remote-control`）、`/background`（官方列 `/tasks` 的别名为 `/bg` `/background`，此项一致）。

**判定**：这批条目**不作删除**。它们是实测可复现的证据；官方参考页不收录未安装/未开放的命令，两者不必然矛盾。但凡官方给出了同义的官方命名（`/security-scan`、`/review`、`/branch`），后续文档应优先使用官方命名。

### 官方清单未被实测覆盖的新命令

官方清单中的以下命令在 2026-06-28 实测中未出现，属于此后新增能力：

`/new` `/context-window` `/fast` `/plan` `/goal`（实测有 `/goal` Skill） `/kanban` `/review` `/setup-github` `/theme` `/statusline` `/editor` `/voice` `/shortcuts` `/commands` `/tools` `/marketplace` `/debug` `/verify` `/run` `/run-skill-generator` `/remember` `/mcp-config` `/profile` `/upgrade` `/insights` `/privacy` `/remote-env` `/add-dir` `/docs` `/about` `/release-notes`

另有两条命令出现在专题文档中但**未进入官方 `slash-reference` 清单**（官方内部不一致 [disputed]）：

| 命令 | 出现位置 | 作用 |
| --- | --- | --- |
| `/crontab` | `loop.md`、`loop-reference.md` | 循环/定时任务面板，含 USAGE 列，按 `t` 改轮次上限、按 `b` 改积分上限 |
| `/peers` | `cross-session-messaging.md` | 跨会话 peer 列表与被扣留消息复核（`/peers approve\|deny <id>`） |
| `/security-settings` | `security.md` | 安全扫描级别开关面板 |

### 官方分组清单（速查）

按 9 组的完整命令表见 [[cli-reference-index]]。条件性可用规则：

- 需功能开关：`/agents` `/plan` `/workflows` `/marketplace`
- 需管理员权限：`/skills`
- 被禁用时给提示：`/mcp`
- 地区限制：`/setup-github` 在 CN 区不可用

### 实测清单存档

以下三张表是 2026-06-28 `qoder 1.0.16` 的原始实测记录，作为证据保留。

**TUI 命令（27 个已验证）** [verified-by-api]

| 命令 | 用途 | 别名 |
| --- | --- | --- |
| `/agents` | 管理 Subagent 配置 | |
| `/tasks` | 查看后台任务 | |
| `/diff` | 查看未提交变更 + 逐 turn diff | |
| `/context` | 上下文用量可视化 | |
| `/background` | 后台运行会话 | `/bg` |
| `/branch` | 分支对话 | |
| `/rewind` | 回退对话/代码到检查点 | `/checkpoint` `/undo` |
| `/btw` | 快速侧面提问 | |
| `/config` | 配置管理 | `/settings` |
| `/memory` | 记忆管理（`AGENTS.md`） | |
| `/model` | 模型选择 | |
| `/skills` | 技能列表与管理 | |
| `/status` | 系统状态 | |
| `/resume` | 恢复历史会话 | `/continue` |
| `/permissions` | 权限规则管理 | `/allowed-tools` |
| `/mcp` | MCP 服务器管理 | |
| `/hooks` | Hook 配置查看 | |
| `/help` | 帮助 | |
| `/export` | 导出对话为文本 | |
| `/copy` | 复制最后响应到剪贴板 | |
| `/usage` | 用量统计 | `/cost` `/stats` |
| `/login` | 登录 | |
| `/logout` | 登出 | |
| `/exit` | 退出 | `/quit` |
| `/rename` | 重命名会话 | |
| `/remote-control` | 远程控制 | `/rc` |
| `/plugin` | 插件管理 | |

**Skill 命令（8 个已激活）** [verified-by-api]

| 命令 | 实测结果 | 说明 |
| --- | --- | --- |
| `/compact` | 执行成功 | 压缩对话历史 |
| `/batch` | Skill activated | 大规模并行变更（worktree） |
| `/goal` | 返回状态 | 持续工作直到条件满足 |
| `/security-review` | Skill activated | 安全审查 |
| `/loop` | Skill activated | 循环执行 prompt |
| `/deep-research` | Skill activated | 多源深度研究 |
| `/simplify` | Skill activated | 代码简化审查 |
| `/init` | 执行成功 | 初始化 `AGENTS.md` |

**框架已支持但需安装 Skill（12 个）** [verified-by-api]

`/doctor` `/fork` `/fast` `/advisor` `/code-review` `/cd` `/focus` `/recap` `/teleport` `/schedule` `/run` `/verify`

其中 `/fast` `/run` `/verify` 已被官方清单收录（分别属模型组与内置 Skills 组），其余 9 条见上文 [disputed] 表。

### 命令覆盖度（vs Claude Code）[cross-reference]

| 类别 | Claude Code | Qoder CLI 实测 | 覆盖率 |
| --- | --- | --- | --- |
| 核心 TUI 命令 | ~30 | 27 已识别 | ~90% |
| Bundled Skill 命令 | ~12 | 8 已激活 + 12 待安装 | ~100%（框架支持） |
| 平台特有命令 | ~19 | 不适用（Anthropic 独有） | N/A |
| **总计（去除平台特有）** | **~50** | **~47** | **~94%** |

按官方 `slash-reference` 的 ~69 条计，Qoder CLI 的斜杠命令面已超过对账基线，该覆盖率表仅作历史参照。

### 自定义命令系统

存储路径：

```text
~/.qoder/commands/<name>.md            # 用户级（全项目生效）
${project}/.qoder/commands/<name>.md   # 项目级（优先于用户级）
```

命名规范：

- 小写字母 + 数字 + 连字符 + 下划线
- 子目录 → `:` 命名空间（`git/commit.md` → `/git:commit`）
- 目录含 `SKILL.md` → 注册为单个 Skill 命令

插件也可注册命令（插件目录下 `commands/`，支持嵌套目录），见 [[cli-plugin]]。

`/commands` 面板按内置、动态、Skill、插件、工作流分类浏览全部可用命令——这是确认"当前环境到底有哪些命令"的权威入口，优于任何静态清单。

### Headless 中使用命令

```bash
qoder -p '/review 重点检查注释'      # 命令 + 额外指令
qoder -p '/git-commit'               # 自定义 prompt 命令
```

只有 Prompt 类与 Skill 类命令可在 headless 下执行；TUI 类命令需要交互界面。详见 [[cli-scripting]]。

## 交叉引用

- [[cli-reference-index]] — 官方 9 组命令完整表与启动标志速查
- [[cli-hook-system]] — Hooks 通过 `/hooks` 管理，同样存在官方/实测清单差异
- [[cli-skill]] — Skill 命令是 `SKILL.md` 的封装
- [[cli-plugin]] — 插件可注册额外命令
- [[cli-subagent]] — `/agents` 管理子代理配置
- [[cli-scripting]] — headless 下的命令执行方式
- [[cli-glossary]] — 官方术语表（`qoder` 命令名的依据）
- [[cli-workflow-engine]] — `/workflows` 面板背后的动态工作流

## 来源

- raw/qodercli/slash-reference.md [official-docs] 2026-08-15
- raw/qodercli/commands.md [official-docs] 2026-08-15
- raw/qodercli/built-ins.md [official-docs] 2026-08-15
- raw/qodercli/run-tasks.md [official-docs] 2026-08-15
- qoder 1.0.16 本地实测 [verified-by-api] 2026-06-28
- raw/_archive/qodercli/command.md [official-docs]（源已下线，内容并入 `commands.md`）
- https://code.claude.com/docs/en/commands [cross-reference]
