# CLI Plugin — 插件系统

> 把命令、Subagent、Skill、Hook、MCP server、输出风格打包成一个目录分发；**约定目录有则加载无则忽略**，安装后必须 `/plugins reload` 或重启才生效。

## 概述

一个插件目录可包含一个或多个扩展资源，安装后被 CLI 自动发现加载。相比手工往 `~/.qoder/` 各目录里塞文件，插件的价值是**一次安装、整体启停、跨环境共享**。

三个作用域、三种分发源（本地目录 / 插件市场 / Git 仓库），启停状态统一记在 `enabledPlugins`。

## 详细内容

### 目录结构（约定优先）

```text
my-plugin/
├── .qoder-plugin/
│   └── plugin.json        # 推荐：manifest
├── commands/              # 自定义斜杠命令
├── agents/                # 自定义 Subagent
├── skills/                # 自定义 Skill
├── hooks/
│   └── hooks.json         # Hook 配置（包裹格式）
├── output-styles/         # 输出风格
├── bin/                   # 插件可执行文件
└── .mcp.json              # 插件附带的 MCP server 声明
```

| 目录 / 文件 | 用途 |
| --- | --- |
| `commands/` | 注册斜杠命令，结构与 `~/.qoder/commands/` 一致 |
| `agents/` | 注册 Subagent；**可声明 `isolation: worktree`**，适合发布需隔离执行的实现类 Subagent |
| `skills/` | 注册 Skill，结构与 `~/.qoder/skills/` 一致 |
| `hooks/hooks.json` | Hook 配置，**必须用 `{ "hooks": ... }` 包裹** |
| `output-styles/` | 自定义输出风格，见 [[cli-output-styles]] |
| `bin/` | 插件提供的可执行文件 |
| `.mcp.json` | MCP server 声明，见 [[cli-tool-mcp]] |

**未声明 manifest 时，CLI 按约定加载并把目录名作为插件名。**

### manifest 字段

`plugin.json` **仅 `name` 必填**：

| 字段 | 必填 | 说明 |
| --- | :-: | --- |
| `name` | **是** | 唯一标识；**不能含空格**，建议 kebab-case |
| `version` | 否 | 语义化版本号 |
| `description` / `author` / `homepage` / `repository` | 否 | 元信息 |
| `license` | 否 | SPDX 标识（如 `MIT`） |
| `keywords` | 否 | 发现和分类用的标签数组 |

进阶：manifest 还可显式声明 `commands` / `agents` / `skills` / `hooks` / **`outputStyles`** 覆盖目录约定或使用内联内容。注意**命名不一致**：manifest 字段是驼峰 `outputStyles`，对应目录是 `output-styles/`。

> 官方建议始终声明 `name` 与 `version`——否则插件在 `plugins list`、`enabledPlugins` 里只能用目录名标识，不利于跨环境识别。

### 三个安装作用域

| 作用域 | 配置写入 | 适用 |
| --- | --- | --- |
| `user`（默认） | 用户级 | 个人常用插件 |
| `project` | 项目级 `settings.json`，**可提交 git** | 团队共享的项目专属插件 |
| `local` | 项目级 `settings.local.json`，建议 gitignore | 本地实验性插件 |

### 命令全表（`qoder plugins`，别名 `plugin`）

| 命令 | 选项 |
| --- | --- |
| `plugins install <path\|name>` | `-s, --scope <user\|project\|local>` |
| `plugins uninstall <name>`（别名 `remove` / `rm`） | `-s, --scope`、**`--keep-data`**（保留数据目录） |
| `plugins enable <name>` | `-s, --scope`（不填自动选择） |
| `plugins disable <name>` | `-s, --scope`、**`-a, --all`**（一键禁用作用域内全部已启用插件） |
| `plugins list` | `--json`、`-o, --output-format <text\|json>`、**`--plugin-dir <dirs...>`**（额外扫描目录并合并进列表，**不会自动安装**）、`--available`（市场中可安装但未安装的） |
| `plugins validate <path>` | 开发期校验目录结构，列出发现的组件 |
| `plugins update <name>` | 更新已安装的市场插件 |

```bash
qoder plugins install ~/my-plugin --scope project
qoder plugins list --available --json
```

**`validate` 与 `install` 的宽严不同**：目录里完全没有约定子目录时 `validate` 只打印提示、**不失败**；但 `install` 要求**至少包含一个可识别的组件或资源**（约定目录或 manifest 显式声明均可）。

安装输出形如 `Plugin "my-plugin@local" installed successfully. Run /plugins reload to apply.`——**必须重启 CLI 或 `/plugins reload`**。

### `enabledPlugins` 与插件 ID

```json
{
  "enabledPlugins": {
    "my-plugin@local": true,
    "another-plugin@local": false
  }
}
```

- `true` 启用，`false` **显式禁用**；被禁用的插件不会在新会话中加载
- **key 必须与插件 ID 完全匹配**：本地安装形如 `name@local`，市场安装形如 `name@marketplace-name`
- 用 `plugins list` 查看实际 ID；**用命令改比手工编辑可靠**（命令会处理作用域选择与依赖关系）

### 插件 Hook：包裹格式与两个环境变量

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command", "command": "\"${QODER_PLUGIN_ROOT}\"/scripts/check.sh" }
        ]
      }
    ]
  }
}
```

> **`settings.json` 直接写 `hooks` 字段；插件的 `hooks/hooks.json` 外层多一层 `{ "hooks": ... }` 包裹。** 少这一层是插件 Hook 不生效的常见原因。

| 环境变量 | 说明 |
| --- | --- |
| `QODER_PLUGIN_ROOT` | 当前插件的**安装根目录** |
| `QODER_PLUGIN_DATA` | 当前插件的**数据目录**，独立于安装目录，**便于跨升级保留状态** |

事件清单与配置细节见 [[cli-hook-system]]。

### 插件市场

| 操作 | 命令 |
| --- | --- |
| 添加（Git HTTPS/SSH） | `qoder plugins marketplace add https://git.example.com/org/m.git` |
| 添加（owner/repo 简写） | `qoder plugins marketplace add org/my-marketplace` |
| 添加（本地目录 / marketplace.json URL） | `... add /path/to/marketplace` / `... add https://example.com/marketplace.json` |
| 列出 | `qoder plugins marketplace list [--json]` |
| 更新指定 / 全部 | `qoder plugins marketplace update [my-marketplace]` |
| 移除 | `qoder plugins marketplace remove my-marketplace` |

> **移除市场时，从该市场安装的插件也会被一并卸载。**

添加市场后可直接用插件名安装：`qoder plugins install hello-world`，CLI 自动在已配置市场中查找。

### 插件资源的安全裁剪与优先级

| 资源 | 关键行为 |
| --- | --- |
| Subagent | **Plugin 优先级高于 Project**；`hooks`、`mcpServers`、`permissionMode` 被移除，`isolation` 仅保留 `worktree`。见 [[cli-subagent]] |
| Skill | 插件 Skill 参与同名覆盖，但**用户级 Skill 最高**。见 [[cli-skill]] |
| 输出风格 | **插件强制风格优先于 `outputStyle` 配置项**；多个强制风格取第一个。见 [[cli-output-styles]] |
| 命令 | 与用户/项目命令同处斜杠命令空间。见 [[cli-command-system]] |

这四条优先级方向各不相同，是插件"装了行为和预期不一致"的主要来源。

## 交叉引用

- [[cli-subagent]] — 插件 Subagent 的安全裁剪与 Plugin > Project 优先级
- [[cli-skill]] — 插件 Skill 与用户级/项目级的覆盖关系
- [[cli-hook-system]] — 包裹格式、`QODER_PLUGIN_ROOT` / `QODER_PLUGIN_DATA`
- [[cli-command-system]] — `commands/` 注册的斜杠命令
- [[cli-tool-mcp]] — 插件 `.mcp.json` 声明的 MCP server
- [[cli-output-styles]] — 插件强制输出风格的最高优先级
- [[cli-config-scope]] — `enabledPlugins` 在三层 settings 中的位置
- [[cli-troubleshooting]] — 插件装了没反应的排查顺序
- [[cli-reference-index]] — `plugins` 子命令与选项速查
- [[cli-glossary]] — Plugin / Plugin Marketplace 官方定义

## 来源

- raw/qodercli/plugins.md [official-docs] 2026-08-15
- raw/qodercli/plugins-reference.md [official-docs] 2026-08-15
