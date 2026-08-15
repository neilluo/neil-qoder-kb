# Rules（规则系统）

> 把编码标准与项目约定写成文件注入提示词，让 Agent 每次输出都符合项目规范；存放于 `.qoder/rules`，仅对当前项目生效，所有活跃规则合计上限 100,000 字符（超出被截断）。

## 概述

Rules 是**你显式写下的强约束**，与知识引擎自动积累的软知识（见 [[desktop-memory]]）互补。它是提示词层面的确定性手段：每次会话都注入，不依赖模型"想不想看"。四种触发方式决定了一条规则是永久生效、按文件生效、按需引入还是交给模型判断。

## 详细内容

### 存放位置与共享

| 项目 | 说明 |
|------|------|
| 目录 | `.qoder/rules` |
| 生效范围 | **仅当前项目** |
| 团队共享 | 提交进 Git 即可共享 |
| 仅本地使用 | 把 `.qoder/rules` 加入项目 `.gitignore` |
| 容量上限 | **所有活跃规则文件合计 100,000 字符，超出部分被截断** |

⚠️ 超限是**静默截断**而非报错 —— 规则越写越多却发现 Agent 不听话时，先算总字符数。

### 四种规则类型

| 类型 | 触发方式 | 适用场景 |
|------|----------|----------|
| **手动引入** | `@rule` 手动应用 | 按需工作流、自定义提示词 |
| **模型决策** | Agent 评估规则描述后自行判断是否加载 | 场景化任务（生成测试 / 写注释） |
| **始终生效** | 所有会话自动注入 | 项目级编码风格、文档格式 |
| **指定文件生效** | 匹配 glob 模式的文件被涉及时注入 | 语言/目录特定规则 |

选型经验：**"始终生效"是消耗字符预算的大户**，只放真正全局的约束；语言或模块专属的规则改用"指定文件生效"，既省预算也更精准。[inferred]

### AGENTS.md 兼容性

- 把 `AGENTS.md` 复制到项目目录即自动识别，**无需额外配置**；
- **冲突时 `.qoder/rules` 优先于 `AGENTS.md`**。

这条优先级很关键：如果项目里同时有两套说法，改 `AGENTS.md` 不会覆盖规则文件。

### 与其它上下文机制的边界

| 机制 | 性质 | 何时选它 |
|------|------|---------|
| **Rules** | 显式、确定性、每次注入 | 必须遵守的约定 |
| **Memory** | 自动积累、软性 | 个人偏好、踩坑记录，见 [[desktop-memory]] |
| **Repo Wiki / 知识卡片** | 编译产物、按需检索 | 理解项目结构，见 [[desktop-knowledge-engine]] |
| **Hooks** | 执行期拦截 | 规则光靠提示词管不住时的硬门禁，见 [[desktop-hook-system]] |

写在 Rules 里的东西模型**可能**遵守；写在 Hooks 里的东西模型**必须**遵守。安全与合规类约束应落到 Hooks。

### 快速添加规则

除手工建文件外，可通过 DeepLink `/rule`（参数 `name` + `text`）一键写入，适合团队规范页给新人用，见 [[desktop-remote-deeplink]]。

### 最佳实践

- 保持简洁聚焦，一条规则只讲一件事；
- 用 Markdown 结构化（标题 + 列表 + 代码块）；
- 附**"良好"代码示例**，比抽象描述有效得多；
- 观察 Agent 输出后迭代优化；
- 用 `/better-harness` 定期评估规则资产是否真的起作用，见 [[desktop-better-harness]]。

### Desktop 与 CLI 的差异边界

规则文件格式与 `AGENTS.md` 兼容策略在两侧一致，`.qoder/rules` 目录也是共享的，因此**同一份规则对 Desktop 与 CLI 同时生效**。差异在于 Desktop 有规则管理 UI 与 `@rule` 引用交互，CLI 侧靠文件与命令；CLI 的记忆/规则体系见 [[cli-memory-system]]。[inferred]

## 交叉引用

- [[desktop-editor]] — 规则在 Editor 的 Ask / Agent 模式中生效
- [[desktop-quest]] — Quest 中的 Agent 与 Experts 同样受规则约束
- [[desktop-memory]] — 自动积累的软知识，与显式规则互补
- [[desktop-knowledge-engine]] — 另一条注入项目上下文的路径
- [[desktop-hook-system]] — 把"必须遵守"的规则变成执行期硬门禁
- [[desktop-better-harness]] — 评估 Rules 资产在五维度中的贡献
- [[desktop-remote-deeplink]] — 用 `/rule` DeepLink 一键分发规则
- [[cli-memory-system]] — CLI 侧共享同一 `AGENTS.md` 格式

## 来源

- raw/qoderdesktop/user-guide/rules.md [official-docs] 2026-08-15
- raw/qoderdesktop/extensions/hooks.md [official-docs] 2026-08-15
