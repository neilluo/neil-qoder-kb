# CLI Skill — 技能系统

> 把领域专业知识打包成 `SKILL.md` 目录，模型按 `description` 自主判断何时调用；**同名时用户级覆盖项目级**——与 Subagent、settings 的优先级方向相反，是最容易踩的一条。

## 概述

每个 Skill 是一个目录，唯一必需文件是 `SKILL.md`（YAML frontmatter + Markdown 指令），可附带参考文档、脚本、模板。

三阶段工作原理：

1. **启动时只加载名称和描述**——保持快速启动，同时让模型知道各 Skill 的适用场景
2. **请求与描述匹配时才加载完整 `SKILL.md`**——部分 Skill 可直接执行，需要额外能力的会请求授权
3. **模型按指令执行**，按需加载引用文件或运行脚本

第 1 条决定了一件事：**`description` 是唯一被常驻加载的内容，写得好不好直接决定 Skill 会不会被触发**。

## 详细内容

### 存储位置与优先级

| 位置 | 路径 | 作用域 | 适用 |
| --- | --- | --- | --- |
| **用户级** | `~/.qoder/skills/{skill-name}/SKILL.md` | 当前用户所有项目 | 个人工作流、实验性 Skill、个人工具 |
| **项目级** | `.qoder/skills/{skill-name}/SKILL.md` | 仅当前项目 | 团队工作流、项目特定知识、共享脚本 |

> **同名时用户级 Skill 覆盖项目级 Skill。** 官方文档在两处重复强调了这一点。

注意方向差异：**Skill 是「用户级赢」，而 Subagent 是「Project 赢过 User」（见 [[cli-subagent]]），settings 也是「项目级覆盖用户级」（见 [[cli-config-scope]]）**。Skill 是三者中唯一的例外——个人自定义能压过团队共享版本。团队想强制统一 Skill 行为，只能靠插件分发或约定，不能靠项目级目录。

插件也可提供 Skills，见 [[cli-plugin]]。

### 目录结构与渐进式披露

```text
{skill-name}/
├── SKILL.md          # 必需：主文件
├── REFERENCE.md      # 可选：详细参考文档
├── EXAMPLES.md       # 可选：示例
├── scripts/          # 可选：辅助脚本
│   └── helper.py
└── templates/        # 可选：模板
    └── template.txt
```

在 `SKILL.md` 里引用它们实现**渐进式披露**——主文件保持精简，细节按需加载：

```markdown
For better usage, see [REFERENCE.md]. For examples, see [EXAMPLES.md].

Run the helper script:

python scripts/helper.py input.txt
```

### `SKILL.md` 最小格式

frontmatter **必须包含 `name` 和 `description`**：

```markdown
---
name: api-doc-generator
description: Generate comprehensive API documentation from code. Use when creating API docs, documenting endpoints, or generating OpenAPI specs.
---

# API Documentation Generator

When generating API documentation:
1. Identify all API endpoints and routes
2. Document request/response formats
...
```

### `description` 写法（决定能否被触发）

必须包含三样：**功能 + 使用时机 + 触发关键词**。

```yaml
# 不推荐
description: Helps with logs

# 推荐
description: Analyze log files to identify errors, patterns, and performance issues. Use when debugging logs, investigating errors, or monitoring application behavior.
```

官方明确要求"编写描述时应包含用户常用的关键词"——这不是文档风格建议，而是触发机制的直接输入。

### 触发与查看

| 操作 | 方式 |
| --- | --- |
| 自动触发 | 直接描述需求，如"分析这个日志文件中的错误" → 模型调用 `log-analyzer` |
| 手动触发 | `/skill-name` |
| 会话内查看 | `/skills`，或直接问 `What Skills are available?` |
| 非交互管理 | `qoder skills`（别名 `qoder skill`） |
| 文件系统查看 | `ls ~/.qoder/skills/*/SKILL.md` 与 `ls .qoder/skills/*/SKILL.md` |
| 改完后刷新 | **`/skills reload`**（新会话启动时自动加载） |
| 删除 | `rm -rf ~/.qoder/skills/{name}`（**永久，不可恢复**） |

### Skill 与 Command 的区别

| 特性 | Skill | Command |
| --- | --- | --- |
| 触发方式 | **模型自动判断**或输入 `/skill-name` | 只能输入 `/command-name` |
| 主要用途 | 专业领域知识、复杂工作流 | 快速执行预设任务 |
| 存储位置 | `skills/` 目录 | `commands/` 目录 |
| 权限确认 | 视能力而定，**可能需要授权** | 不需要 |

> **Skill 内部转换为特殊类型的 Command，两者共享执行机制。**

这解释了为什么 `/skill-name` 能像命令一样直接调用。命令体系见 [[cli-command-system]]。

选型：需要领域判断、多步骤、团队知识沉淀 → Skill；简单快捷、必须显式触发 → Command。

### 内置与社区 Skill [user-reported]

以下清单来自实际使用观察，**未出现在官方 `skills.md` 中**，随版本与安装情况变化：

| 名称 | 用途 |
| --- | --- |
| `/create-skill` | 引导创建新 Skill |
| `/create-skill-ui` | 生成交互式 HTML Widget 界面 |
| `/create-subagent` | 创建自定义 Subagent |
| `/canvas` | 创建/编辑 `.canvas.tsx` 可视化制品 |
| `/vercel-deploy` | 一键 Vercel 部署 |

社区 Skill 可通过 `npx skills add ...` 从 skills.sh 安装。官方 `slash-reference.md` 未收录这些条目，对账见 [[cli-command-system]]。

### 官方最佳实践

- **一个 Skill 一个领域**：`log-analyzer` / `security-auditor` / `database-migrator` ✅；`coding-helper` ❌ 过于宽泛
- 共享前测试三件事：预期场景能触发、指令清晰、覆盖常见边界情况
- 在 `SKILL.md` 里维护 `## 版本历史`，记录重大变更（如 `v2.0.0 (2026-10-01): API 重大变更`）

### 排查

| 症状 | 检查 |
| --- | --- |
| **Skill 未触发** | ① `ls ~/.qoder/skills/*/SKILL.md` 确认路径 ② frontmatter YAML 语法（缩进、引号匹配）③ `description` 是否够具体 ④ `/skills reload` |
| **执行出错** | 依赖——**CLI 在需要时自动安装依赖或请求权限**；脚本权限——`chmod +x .qoder/skills/my-skill/scripts/*.py` |
| **多个 Skill 冲突** | 描述相似导致混淆，在 `description` 中使用**不同的触发词**区分 |

更多症状分类见 [[cli-troubleshooting]]。

## 交叉引用

- [[cli-subagent]] — 优先级方向相反（Project 高于 User）；`skills` 字段可限制 Subagent 可用 Skills
- [[cli-command-system]] — Skill 内部转为特殊 Command；官方/实测命令清单对账
- [[cli-plugin]] — 插件分发 Skills；团队统一 Skill 的可行路径
- [[cli-config-scope]] — `.qoder/skills/` 在项目目录结构中的位置与文件夹信任
- [[cli-permission-model]] — Skill 请求额外能力时走权限管道
- [[cli-knowledge-repo-wiki]] — Skill 与知识分层的分工（Skill 是流程，知识库是事实）
- [[cli-troubleshooting]] — 扩展加载类问题的统一排查入口
- [[cli-output-styles]] — 插件可强制输出风格，与 Skill 的作用域区分
- [[cli-reference-index]] — `/skills` 与 `skills` 相关配置速查
- [[skill]] — Cloud Agents 的 Skill 概念对比

## 来源

- raw/qodercli/skills.md [official-docs] 2026-08-15
- raw/qodercli/plugins.md [official-docs] 2026-08-15
