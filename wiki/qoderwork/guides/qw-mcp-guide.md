# QoderWork MCP 接入实操（以钉钉 MCP 为例）

> 四步接入任意 MCP 服务：市场取配置 → 「扩展 → 连接器 → + 添加」→ 粘 JSON 或手填 Streamable HTTP → 用一句自然语言验证。绿色圆点 = 连接成功。

## 概述

QoderWork 通过 MCP（Model Context Protocol）接入第三方服务，接入后的服务出现在「连接器 → 已安装 → 自定义」下。本页以**钉钉 MCP 市场**为例走完整流程；同样的四步适用于任何提供 Streamable HTTP 端点的 MCP 服务。

概念与能力边界见 [[qw-connector]]，本页只讲操作。

## 详细内容

### 第 1 步：在 MCP 市场找服务

以 [钉钉 MCP 市场](https://mcp.dingtalk.com) 为例：

1. 打开浏览器访问，未登录先登录；
2. 在 MCP 广场浏览，可用搜索框按关键词（如「文档」「日历」「地图」）或分类筛选；
3. 带 **「平台精选」** 标签的是官方推荐的高质量 MCP；
4. 点卡片进详情页，**先看「支持的工具列表」**——这决定了 Agent 实际能做什么。

钉钉官方常用 MCP：钉钉文档、钉钉日历、钉钉通讯录、钉钉待办、钉钉群聊、高德地图、钉钉 AI 表格。

### 第 2 步：取配置信息（两种，任选其一）

详情页右侧「**使用 MCP**」区域提供两份等价配置。

**方式一：JSON Config**（区域下方，点右上角「复制」）：

```json
{
  "mcpServers": {
    "钉钉文档": {
      "type": "streamable-http",
      "url": "https://mcp-gw.dingtalk.com/mserver/cb3be2c510...key=1b3bf5..."
    }
  }
}
```

**方式二：Streamable Http URL**（区域上方，点右侧「复制」）——只复制 URL 本身。

⚠️ 注意 URL 里带 `key=` 参数，**这是凭据**。别把 JSON 配置贴进公开渠道或提交到仓库；换人使用时应重新申请而不是共享同一条 URL。

### 第 3 步：在 QoderWork 中添加

进入左侧导航「**扩展**」→「**连接器**」，点右上角 **+ 添加**，按上一步复制的内容二选一：

| 你复制的是 | 操作 | 填什么 |
| :--- | :--- | :--- |
| **JSON Config** | + 添加 → **粘贴 JSON 配置** → 弹出「通过 JSON 导入」对话框 → 粘贴 → **导入** | 无需手填 |
| **Streamable Http URL** | + 添加 → **手动填写配置** → 弹出「添加 MCP 服务器」对话框 → **添加** | **服务器类型**：Streamable HTTP；**服务器名称**：易辨识的名字如 `钉钉文档`；**服务器地址**：粘贴 URL；**Headers**：钉钉 MCP 一般留空 |

`Headers` 字段是通用能力——需要 Bearer Token 等鉴权头的第三方 MCP 走这里，钉钉因为 key 已在 URL 里所以留空。

### 第 4 步：验证

添加完成后服务出现在「**连接器**」→「**已安装**」→ **自定义** 下：

| 观察点 | 含义 |
| :--- | :--- |
| 服务名左侧**绿色圆点** | 连接成功 |
| 展开条目 | 查看该服务提供的**工具列表** |

再用一句自然语言做端到端验证：

| 接入的服务 | 试着说 |
| :--- | :--- |
| 钉钉文档 | 「帮我找一下名为 XX 的文档」 |
| 高德地图 | 「帮我查一下北京的天气」 |
| 钉钉日历 | 「帮我创建一个明天上午 10 点的日程」 |

QoderWork 正常调用并返回结果即接入成功。第二重客观确认方式：任务监控面板的 **Skills & MCP** 栏会列出本轮实际用到的 MCP 工具（见 [[qw-ui]]）。

### 排障速查

| 症状 | 可能原因与处理 |
| :--- | :--- |
| 圆点不是绿色 | URL 复制不全（key 参数被截断）；或市场端凭据已过期，回市场重新复制 |
| 圆点绿但 Agent 不调用 | 需求描述与工具用途不匹配——先在详情页确认「支持的工具列表」里真的有这个能力；说得更具体一些 |
| 需要鉴权头的第三方 MCP 连不上 | 检查是否漏填 `Headers` |
| 想统一拦截所有 MCP 调用 | MCP 工具名形如 `mcp__server__tool`，可用 [[qw-hooks]] 的 `PreToolUse` + matcher 正则 `"mcp__.*"` |

### 与其它产品 MCP 配置方式的差异

| 维度 | QoderWork | [[cli-tool-mcp]] | [[desktop-mcp]] |
| :--- | :--- | :--- | :--- |
| 配置入口 | GUI：扩展 → 连接器 → + 添加 | 配置文件 / CLI 命令 | IDE 设置面板 |
| 配置形态 | 粘 JSON 或表单手填 | `mcpServers` JSON | JSON |
| JSON schema | `mcpServers.<name>.{type,url}` | 同源结构 | 同源结构 |
| 传输类型 | Streamable HTTP（文档示例） | 更多（含 stdio 本地进程） | 见对应页 |

`mcpServers` 这层 JSON 结构三个产品同源，**所以从钉钉市场复制的同一份 JSON 也能贴到 CLI / Desktop 里用**。反过来，CLI 侧常用的 stdio（本地命令行 MCP）在 QoderWork 文档里没有出现过，是否支持待验证 `[inferred]`。

## 交叉引用

- [[qw-connector]] — 连接器全貌：浏览器、macOS 原生应用、Microsoft 365、集成市场与自定义 MCP
- [[qw-ui]] — 「扩展 → 连接器」入口位置与 Skills & MCP 验证栏
- [[qw-im-channel]] — 钉钉生态的另一条路径：把 QoderWork 接进群聊
- [[qw-hooks]] — 用 `"mcp__.*"` 正则统一拦截 MCP 工具调用
- [[qw-expert-kit]] — 专家套件自带「数据连接」，是免手配的替代路径
- [[cli-tool-mcp]] — Qoder CLI 的 MCP 配置，`mcpServers` 结构同源
- [[desktop-mcp]] — Qoder Desktop 的 MCP 接入
- [[qw-use-cases]] — MCP 接好之后的典型玩法

## 来源

- raw/qoderwork/mcp-walkthrough.md [official-docs] 2026-08-15
- raw/qoderwork/connectors.md [official-docs] 2026-08-15 — 连接器页面结构与已安装分类
- raw/qoderwork/hooks.md [official-docs] 2026-08-15 — MCP 工具名格式 `mcp__server__tool`
- raw/qoderwork/chat-basics.md [official-docs] 2026-08-15 — 任务监控 Skills & MCP 面板
