# Connector（连接器）

> Waker 对接外部应用和 MCP 服务的桥梁——四种添加方式，凭据保存在受保护的环境变量中。

## 概述

Connector 是 QoderWake 中将外部应用和 MCP 服务能力桥接给 Waker 的机制。入口是 **Waker 详情 →「连接器」**。它与 Skill、IM 渠道构成三条不同的扩展通道：连接器让 Waker **调用外部工具**，Skill 提供**可复用的工作方法**，IM 渠道让**外部会话把消息交给 Waker**。

## 详细内容

### 四种添加方式

| 当前情况 | 选择 |
|----------|------|
| 使用产品内置服务，例如 DingTalk DWS | 「系统」 |
| 使用页面提供的应用集成 | 「应用」 |
| 新增单个自定义 MCP 服务 | 「手动填写配置」 |
| 已有完整的 `mcpServers` 配置 | 「粘贴 JSON 配置」 |

**手动填写配置**：填写名称、启动命令或服务器地址，按需设置环境变量、Headers 和超时时间。
**粘贴 JSON 配置**：粘贴包含 `mcpServers` 的完整 JSON，确认页面正确识别服务后点「导入」。

> ⚠️ 保存前确认命令或 URL 可用，**只开放必要目录**；**凭据保存在受保护的环境变量中**，不要写入对话、知识库或日志。

### 授权与验证顺序（官方固定四步）

1. 状态为「需要授权」时完成授权
2. 点击「检测」或「重新检测」，等待状态变为「已连接」
3. 刷新工具，**只启用当前 Waker 需要的工具**
4. 新建对话，用**最小任务**验证调用

状态不是「已连接」或**工具数量为 0** 时，重新检查配置、授权和启动命令，再执行检测。排查见 [[waker-troubleshooting]]。

### DingTalk DWS MCP（系统连接器）

可在授权范围内**读取、总结和发送钉钉群消息**。配置：Waker →「连接器」→「系统」→「DingTalk DWS」→ 按提示安装/更新/授权 DWS CLI → 刷新页面确认「已连接」。

授权后先在普通对话中验证三件事：读取测试群的少量消息、生成总结、向指定测试群发送固定文案。

> ⚠️ 正式自动发消息前，应**限制目标群和发送频率**，并在任务描述中写明"错误时不发送"。**修改连接器后需新开对话测试。**

DWS 也是群聊答疑专员手动搜索会话的前置依赖，见 [[waker-qa-specialist]]。

### 连接器 / 技能 / IM 三者区别

| 维度 | 连接器 | 技能（Skill） | IM 渠道 |
|------|--------|---------------|---------|
| 本质 | 外部应用与 MCP 工具桥梁 | 可复用的工作方法 | 外部会话入口 |
| 配置入口 | Waker →「连接器」 | Waker →「技能」 | 主导航「IM」 |
| 作用方向 | Waker **主动调用**外部 | 改变 Waker **怎么做** | 外部**推消息进来** |

详细对照见 [[waker-skills-integrations]]。

### 早期文档中的服务清单

> ⚠️ **降级标注**：2026-06-28 快照的 `manage-wakers.md` 曾列出 GitHub / Jira / GitLab 三个连接器。现版官方文档**不再枚举**具体应用清单，只按"系统 / 应用 / 手动 / 粘贴 JSON"分类。这三项是否仍作为内置「应用」提供**未获现版文档确认**，以产品内实际列表为准。 [inferred]

## 交叉引用

- [[waker]] — 连接器的宿主实体
- [[waker-skills-integrations]] — Skill / 连接器 / IM 三通道全景
- [[waker-permission]] — 连接器工具受工具防护约束
- [[waker-plugin-system]] — `.mcp.json` 等底层配置文件结构
- [[waker-config-guide]] — 连接器配置实践
- [[waker-troubleshooting]] — 连接器不可用与 DWS `chat_permission_grant` 报错
- [[automated-trigger]] — 事件触发需要连接器来监听外部变化
- [[vault]] — Cloud Agents 中类似的凭据管理机制

## 来源

- raw/qoderwake/skills-and-integrations.md（「添加连接器和 MCP 服务」「DingTalk DWS」） [official-docs] 2026-08-15
- raw/qoderwake/manage-wakers.md（连接器配置项与检查要点） [official-docs] 2026-08-15
- raw/qoderwake/troubleshooting.md（连接器不可用排查） [official-docs] 2026-08-15
- raw/qoderwake/manage-wakers.md（GitHub / Jira / GitLab 清单，现版已不再列出） [official-docs] 2026-06-28
