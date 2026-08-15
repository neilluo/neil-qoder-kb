# CLI Permission Model — 权限模型

> 五种权限模式 + 三分结果（allow/ask/deny）+ 7 层规则来源 + Hook 双注入点，决定每次工具调用是否执行；**Hook 的决策优先级高于任何权限模式**，这是唯一不可绕过的拦截点。

## 概述

权限模型在"自动化程度"和"安全宽松度"两个维度上定位，由四层机制协同：

1. **权限模式**——全局基调（default / accept_edits / auto / bypass_permissions / dont_ask）
2. **权限规则**——`permissions.allow` / `ask` / `deny`，按 7 层来源合并
3. **工具自身安全检查**——危险命令检测、敏感路径检测
4. **Hook**——`PreToolUse` 与 `PermissionRequest` 两个注入点，可短路上述全部

三个最容易踩的坑：**`dont_ask` 是拒绝而不是静默批准**、**非默认模式只在可信目录生效**、**Hook 的 deny 连 YOLO 都拦得住**。

## 详细内容

### 五种权限模式

| 模式 | 适用场景 | 行为 |
| --- | --- | --- |
| `default` | 常规交互式使用 | 安全读取和内部动作自动执行；敏感操作请求确认 |
| `accept_edits` | 日常编码任务 | 自动批准**工作目录内**的安全文件编辑；Shell 命令、外部动作、敏感路径仍走正常检查 |
| `auto` | 自动化运行、Goal 执行 | **零弹窗**。安全读取和工作区内编辑自动批准；风险动作被拒绝或交给 **AI 分类器**判断 |
| `bypass_permissions`（YOLO） | 仅可信本地实验 | 跳过所有批准提示，全部放行 |
| `dont_ask` | 必须不弹窗的 headless 流程 | **从不询问**。任何原本需要询问的动作都被**拒绝** |

`auto` 与 `dont_ask` 都做到"零弹窗"，区别在于风险动作的归宿：`auto` 交给 AI 分类器裁决（可能通过），`dont_ask` 一律拒绝。

### 取值的三种写法（大小写不敏感）

| 标准值（snake_case） | camelCase | 别名 |
| --- | --- | --- |
| `accept_edits` | `acceptEdits` | — |
| `bypass_permissions` | `bypassPermissions` | `yolo` / `YOLO` |
| `dont_ask` | `dontAsk` | — |

```shell
# 以下五种写法完全等价
qoder --permission-mode bypass_permissions
qoder --permission-mode bypassPermissions
qoder --permission-mode yolo
qoder --yolo
qoder --dangerously-skip-permissions
```

### `plan` 的特殊地位 [disputed]

- `permissions.md` 与 `glossary.md`：Plan 是独立的**工作状态，不是权限策略**，可与任意权限模式共存
- `--permission-mode plan` 与 `general.defaultPermissionMode: "plan"`：**为兼容旧版本保留**，实际转译为 `default` + 进入 Plan 工作状态
- `settings-reference.md` 的 `general.defaultPermissionMode` 枚举含 `plan`（6 值），而 `glossary.md` 术语表只列 5 个模式且不含 Plan

结论：**功能上 5 个模式 + 1 个兼容别名**。配置枚举里出现 `plan` 不代表它是第 6 种模式。详见 [[cli-plan-mode]] 与 [[cli-glossary]]。

Goal 同理是自主执行状态：`/goal set <目标>` 会**自动切到 `auto` 并锁定 Shift+Tab**，见 [[cli-goal-system]]。

### 模式切换

| 方式 | 说明 |
| --- | --- |
| **Shift+Tab** | 在所有权限模式间循环切换 |
| **Ctrl+Y** | 直达 YOLO |
| `--permission-mode <mode>` | 启动时指定本次会话默认 |
| `--yolo` / `--dangerously-skip-permissions` | 快捷方式 |

> **非默认模式只在可信目录中生效。当前目录未被信任时，Qoder 强制回退到 `default`。**

这是"我明明加了 `--yolo` 还是弹窗"的第一嫌疑，信任机制见 [[cli-config-scope]]。

### 决策顺序（固定五步）

```text
1. deny 规则          → 命中即拒绝
2. 工具自身安全检查    → 危险命令 / 敏感路径检测
3. ask 规则           → 命中标记为需确认
4. allow 规则 + 模式自动允许
5. 仍是 ask           → 交给运行环境消费
```

> **宽泛 allow 规则不等于静默执行**——安全检查和 ask 规则优先级更高。

### `ask` 在四种运行环境下的归宿

| 运行环境 | `ask` 的归宿 | 说明 |
| --- | --- | --- |
| **TUI**（交互式终端） | 弹窗确认 | 用户选择允许/拒绝 |
| **Headless**（`-p`） | **自动拒绝** | `ask` 转为 `deny` |
| **SDK**（stdio 协议） | 发 `canUseTool` 回调给宿主 | 宿主程序决定 |
| **ACP**（IDE 集成） | 发 `requestPermission` RPC | IDE 弹窗或自动决策 |

Headless 场景的完整写法见 [[cli-scripting]]；SDK 与 ACP 见 [[cli-cloud-remote]]。

### 规则来源：7 层优先级 [disputed]

官方小节标题写作「配置来源（8 层优先级）」，**但表格只列出 7 行**（层级 1–7）。以表格为准：

| 层级 | 来源 | 位置 |
| --- | --- | --- |
| 1 | `userSettings` | `~/.qoder/settings.json` |
| 2 | `projectSettings` | `<project>/.qoder/settings.json`（团队共享） |
| 3 | `localSettings` | `<project>/.qoder/settings.local.json`（本机，建议 gitignore） |
| 4 | `flagSettings` | `--settings <path>` 指定的文件 |
| 5 | `cliArg` | `--allowed-tools` / `--disallowed-tools` / `--tools` / `--permission-mode` |
| 6 | `command` | 会话中 `/allow` `/deny` —— **持久化到 `settings.local.json`** |
| 7 | `session` | 弹窗中"本次会话允许"，进程退出即失效 |

高优先级覆盖低优先级。组织策略开启 **`allowManagedPermissionRulesOnly`** 时只使用策略托管的规则，本地全部 7 层失效。

### 规则语法

| 形式 | 含义 |
| --- | --- |
| `ToolName` | 作用于整个工具 |
| `ToolName(content)` | 作用于某个路径、命令、agent 类型或工具支持的特定内容 |
| `*` | 匹配所有工具 |
| `ToolName(*)` | 等同于 `ToolName` |

规范工具名：`Read` `Edit` `Write` `Bash` `Grep` `Glob` `WebFetch` `WebSearch` `Agent`，以及 `mcp__github__create_issue` 这类 MCP 全限定名。内容含括号需转义：`"Bash(python -c \"print\\(1\\)\")"`。

### 文件路径规则：四种根

写入规则用 **`Edit(...)`**，它同时覆盖 `Edit` / `Write` / `NotebookEdit`；**某路径的 `Edit(...)` allow 隐含允许读取同一路径**。匹配为 gitignore 风格。

| 模式 | 根 |
| --- | --- |
| `/src/**` | **规则来源根目录**——project/local settings 相对项目根，user settings 相对 home |
| `~/Documents/**` | home 目录 |
| `//tmp/data/**` | 系统 `/` 绝对路径，**必须双斜杠** |
| `*.secret` | 无根文件名模式，任意位置匹配 |

第一行是最隐蔽的陷阱：同一条 `Read(/src/**)` 写在用户级 settings 里指的是 `~/src/`，不是项目的 `src/`。

### Bash 规则与保守匹配

| 规则 | 匹配 |
| --- | --- |
| `Bash(npm run build)` | 精确 |
| `Bash(npm run test:*)` | `npm run test` 及以 `npm run test ` 开头的命令 |
| `Bash(git log *)` | glob 风格通配 |

四条保守策略：

- **`deny` 和 `ask` 会穿透常见 wrapper 与环境变量前缀**——`Bash(rm -rf:*)` 仍能拦住被包装过的破坏性命令
- 前缀/通配 `allow` **不会静默批准复合命令**，除非每个顶层命令片段都能独立被允许
- 可证明只读的 shell 命令，在 deny/ask/路径检查之后可被自动允许
- **危险命令（破坏性删除、force push）即使有宽泛 allow 也可能强制确认**；`auto` 模式下直接拒绝

官方明确建议：除非完全信任当前会话，**避免 `Bash` 或 `Bash(*)` 这类宽泛规则**。

### Web 与 MCP 规则

| 规则 | 含义 |
| --- | --- |
| `mcp__github__create_issue` | 单个 MCP 工具 |
| `mcp__github__*` / `mcp__github` | 该 server 下全部工具 |
| `mcp__*` | 所有 MCP 工具 |

MCP server 配置可用 `alwaysAllow` 为该 server 工具自动允许；单次运行限定 server 用 `--allowed-mcp-server-names context7,github`。见 [[cli-tool-mcp]]。

### 信任目录与受保护路径

启动时的 CWD 是**主信任目录**。信任目录内：文件读取默认 allow、写入在 `accept_edits`/`auto` 下可自动批准、非默认模式才生效。

扩展信任：`--add-dir ../shared`、`/add-dir`、`permissions.additionalDirectories`，永久信任用 `permissions.trustDirectories`。

**受保护路径**（编辑它们会改变执行行为、凭据或工具行为）：`.git`、`.vscode`、`.idea`、`.husky`、大多数 `.qoder` 配置文件、`.bashrc`/`.zshrc` 等 shell 启动文件、Git 配置、`.mcp.json`、`.ripgreprc`。常规交互式模式下需明确批准；**`auto` 模式下直接拒绝**。

### Auto 模式的分类器软引导

```json
{
  "autoMode": {
    "allow": ["running npm/yarn/pnpm scripts defined in package.json"],
    "soft_deny": ["deleting files outside the test directory", "modifying CI/CD configuration"],
    "environment": ["This is a Node.js monorepo with pnpm workspaces"]
  }
}
```

| 字段 | 作用 |
| --- | --- |
| `allow` | 分类器倾向自动批准的操作描述 |
| `soft_deny` | 分类器倾向拒绝的操作描述 |
| `environment` | 提供给分类器的环境上下文 |

两个关键性质：这些是**软引导**（注入分类器 prompt，最终仍由 AI 决策，不是硬规则）；**`autoMode` 只从用户全局 settings 和 localSettings 读取，项目 settings 被排除**以防恶意权限提升。

### 组织级硬禁用

| 配置 | 效果 |
| --- | --- |
| `security.disableYoloMode: true` | `--yolo`、`--permission-mode bypass_permissions`、Ctrl+Y 全部不可用；Shift+Tab 循环跳过该模式；**子 agent 声明 bypass 时降级为 acceptEdits** |
| `general.plan.enabled: false` | `/plan` 不可用，`--permission-mode plan` 回退 default，**EnterPlanMode/ExitPlanMode 工具不注册** |

### Hook：两个注入点与不可绕过性

| Hook 事件 | 触发时机 | 权限影响 |
| --- | --- | --- |
| `PreToolUse` | 工具执行前（权限检查阶段） | 返回 `permissionDecision: "allow" \| "deny" \| "ask"` 直接覆盖权限管道结果 |
| `PermissionRequest` | 权限管道产出 `ask` 后、弹窗前 | 返回 `decision.behavior` 为 `allow` / `deny`，代替用户交互 |

其他 Hook 事件（`PostToolUse`、`SessionStart`、`Stop` 等）**不参与**权限决策。

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "deny",
    "permissionDecisionReason": "Command blocked by security policy"
  }
}
```

`PermissionRequest` 输出为 `decision: { behavior, updatedInput, updatedPermissions }`。

完整执行顺序：

```text
1. PreToolUse Hook          → 返回 allow/deny 则短路
2. 权限管道（规则 + 模式 + 安全检查）
3. 结果 ask → PermissionRequest Hook → 返回 allow/deny 则短路
4. 运行环境消费 ask（弹窗 / deny / 回调）
```

> **Hook 的权限决策优先级高于权限模式——即使在 `bypass_permissions` 下，`PreToolUse` 返回 `deny` 仍会阻止执行。**

这是组织级安全策略唯一不可绕过的拦截能力，比 `security.disableYoloMode` 更彻底。事件全表与配置写法见 [[cli-hook-system]]。

## 交叉引用

- [[cli-hook-system]] — `PreToolUse` / `PermissionRequest` 的完整配置与事件清单对账
- [[cli-plan-mode]] — Plan 为何是工作状态而非权限模式
- [[cli-goal-system]] — Goal 自动切 `auto` 并锁定模式切换
- [[cli-scripting]] — Headless 下 `ask` 转 deny 的应对：`--allowed-tools` 白名单
- [[cli-config-scope]] — 三层 settings、文件夹信任与 `security.*` 全表
- [[cli-tool-mcp]] — MCP 工具名规范与 `alwaysAllow`
- [[cli-subagent]] — Subagent 独立权限模式与 bypass 降级
- [[cli-sandbox-network]] — 权限之外的第二道边界：沙箱
- [[cli-authentication]] — 硬性安全开关与安全扫描
- [[cli-glossary]] — 术语表 5 模式的官方措辞
- [[cli-parallel-execution]] — 跨会话消息的收件策略由权限模式反推
- [[cli-reference-index]] — 权限相关配置项与命令速查
- [[permission-model]] — Cloud Agents 的权限模型对比

## 来源

- raw/qodercli/permissions.md [official-docs] 2026-08-15
- raw/qodercli/settings-reference.md [official-docs] 2026-08-15
- raw/qodercli/glossary.md [official-docs] 2026-08-15
