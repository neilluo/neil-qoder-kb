# 插件双层架构

> QoderWake 的插件系统分为 Daemon 级和 Agent 级两层：Daemon 级管理触发器/扩展等平台能力，Agent 级为每个数字员工自动生成个性化的 Hook/MCP/Skills 注入配置。

## 概述

QoderWake 的插件体系分为两层，对应「平台运维」和「员工个性化」两个不同关注点：

- **Daemon 级插件**：影响整个平台——触发器事件源、扩展热重载、HotDeploy 自动升级
- **Agent 级插件**：影响单个员工——AgentPluginManager 为每个 Waker 自动生成 `.qoder-plugin/`

## 官方文档校验（2026-08-15）

新增的 `skills-and-integrations.md` 把扩展体系拆为 **Skill / 连接器 / IM 渠道** 三类，与本页的「双层插件」分层方式不同 —— 它们是**两个不同维度的切分**，不构成矛盾：

| 逆向结论 | 官方依据 | 结果 |
|----------|----------|------|
| 存在 Agent 级的能力注入（每个 Waker 有自己的 Skill / MCP 配置） | ✅ 官方：Skill 与连接器**均在 Waker 详情页逐个配置**，创建 Waker 时即可「按需选择 Skill 或 MCP」 | 升 **[official-docs]** |
| 内置 MCP 注入机制 | ✅ 官方点名 **DingTalk DWS MCP 是「系统」连接器**（区别于用户自建的），即确有平台预置、非用户安装的 MCP | 升 **[official-docs]** |
| 内置技能包（builtin-skills）与技能安装 | ✅ 官方有 Skill 安装与启用流程（`skills-and-integrations.md`） | 能力升 **[official-docs]**，manifest 结构保持 [reverse-engineering] |
| Daemon 级插件管理平台能力（触发器/扩展） | ⚠️ 间接：官方提到「当前页面提供的**其他插件事件**」（见 [[waker-trigger-plugins]]），证实平台级插件存在 | 存在性升 **[official-docs]**，管理命令与注册表保持 [reverse-engineering] |
| HotDeploy 服务、`registry.json`、AgentPluginManager、Hook 命令回调自身二进制 | ❌ 官方未提及 | 保持 **[reverse-engineering]** |

### 官方的三分法（建议优先用于向用户解释）

| 官方分类 | 作用 |
|---|---|
| **Skill** | 提供可复用的**工作方法** |
| **连接器** | 让 Waker **调用外部应用或 MCP 工具** |
| **IM 渠道** | 让**外部会话把消息交给 Waker** |

本页的 Daemon/Agent 双层描述的是**这三类能力在实现上怎么被加载和注入**，两者可以叠加阅读。 [inferred]

> 官方安全纪律：「按最小权限启用 Skill、连接器和 IM 渠道，先验证只读能力，再开放写入或发消息能力。」特别提醒：「钉钉用户」一类**代发模式会以本人身份发送 AI 回复**，启用前应严格限制监听会话范围。 [official-docs]

## 详细内容

### Daemon 级插件

#### 管理命令

```bash
qoderwake plugin list                      # 列出已安装插件
qoderwake plugin info <name>               # 插件详情
qoderwake plugin install <dir|zip>         # 安装插件
qoderwake plugin enable <name>             # 启用
qoderwake plugin disable <name>            # 禁用
qoderwake ext list                         # 列出扩展
qoderwake ext reload                       # 热重载扩展
qoderwake ext enable/disable <name>        # 扩展开关
```

#### 当前已安装（bundled）

| 插件 | 版本 | 说明 |
|------|------|------|
| aone | 1.0.3 | Aone 工单触发器 |
| dingtalk | 1.0.9 | 钉钉消息触发器 |

#### HotDeploy 服务

- 每 60 分钟自动检查插件更新
- 从 bundled 源自动拉取新版本
- `forceUpgrade: true` 标记的插件会强制升级

#### 注册表

`~/.qoderwake/plugins/registry.json`：

```json
{
  "schema": "qoderwake.plugin.registry.v1",
  "plugins": {
    "aone": {
      "versions": {
        "1.0.3": {
          "manifestHash": "sha256:...",
          "installedAt": "...",
          "enabled": true
        }
      }
    }
  }
}
```

### Agent 级插件

#### AgentPluginManager

每次 Waker 创建或更新时，AgentPluginManager 自动在 `.qoder-plugin/` 下生成：

| 文件 | 说明 |
|------|------|
| plugin.json | 声明关联的 skills 列表 |
| .mcp.json | 注入 MCP 服务（如 qoderwake_memory） |
| hooks/hooks.json | 配置 8 个生命周期 Hook |
| output-styles/*.md | 行为注入规范 |
| skill-versions/ | 技能版本快照（Git-based） |

#### 内置 MCP 注入

`.mcp.json` 自动注入 `qoderwake_memory` MCP 服务：

```json
{
  "mcpServers": {
    "qoderwake_memory": {
      "type": "sse",
      "url": "http://127.0.0.1:19820/api/internal/builtin-mcp/qoderwake_memory/sse",
      "headers": {
        "x-qoderwake-builtin-mcp-token": "..."
      }
    }
  }
}
```

提供工具：`memory_search` / `memory_add` / `memory_update` / `memory_remove`

#### 内置技能包管理

BuiltinSkillManager 通过 manifest 管理技能安装：

`~/.qoderwake/resources/builtin-skills/manifest.json`：
```json
{
  "skills": [
    {
      "skillId": "qoderwake-assistant",
      "name": "QoderWake Assistant",
      "version": "2.1.6",
      "contentHash": "sha256:...",
      "enabled": true
    }
  ]
}
```

技能从 OSS 自动拉取 ZIP 包并安装到 Waker 的 plugin 目录。

### 两层协同关系

```
Daemon 级
├── 触发器插件（aone/dingtalk/github）→ 产生事件
├── 扩展管理（ext reload/enable/disable）
└── HotDeploy（每 60 分钟自动升级）
     ↓ 配置注入
Agent 级（每个 Waker 独立一份）
├── plugin.json → 声明技能
├── .mcp.json → 注入 memory MCP
├── hooks.json → 配置 Hook 链
└── output-styles → 行为规范
```

**关键缝合点**：Daemon 通过 Hook 命令调用自身二进制，将平台能力注入到底层 QoderCLI：

```bash
qoderwake __plugin_hook qoderwake_permission_guard pre-tool-use
qoderwake __plugin_hook qoderwake_memory session-start
```

## 交叉引用

- [[waker-trigger-plugins]] — Daemon 级的 3 个触发器插件详情
- [[waker-hook-lifecycle]] — Agent 级 Hook 链的 8 个阶段
- [[waker-identity-system]] — Agent 级的身份卡和 plugin 生成
- [[waker-daemon]] — Daemon 进程管理插件的生命周期
- [[cli-plugin]] — QoderCLI 底层的插件系统

## 来源

- raw/qoderwake/skills-and-integrations.md [official-docs] 2026-08-15（Skill / 连接器 / IM 渠道 三分法、DingTalk DWS MCP 为系统连接器、最小权限纪律、代发模式风险）
- raw/qoderwake/manage-wakers.md [official-docs] 2026-08-15（创建时按需选择 Skill 或 MCP）
- ~/.qoderwake/plugins/registry.json [reverse-engineering] 2026-06-30
- ~/.qoderwake/data/workers/<id>/.qoder-plugin/ 结构分析 [reverse-engineering] 2026-06-30
- ~/.qoderwake/resources/builtin-skills/manifest.json [reverse-engineering] 2026-06-30
