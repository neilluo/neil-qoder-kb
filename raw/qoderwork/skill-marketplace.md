# 能力市场

> 在 QoderWork 内置的能力市场中浏览、搜索和安装技能，一键扩展 QoderWork 的能力边界。

能力市场（Skill Marketplace）是 QoderWork 内置的技能商店，汇集了官方和社区贡献的各类技能。你可以在这里发现新的能力、一键安装，并让 QoderWork 覆盖更多工作场景。

## 打开能力市场

在 QoderWork 左侧导航栏中点击 **技能** 图标，即可进入能力市场。

![技能市场](/images/qoderwork-skill-marketplace-zh.png)

## 浏览与搜索

### 按分类浏览

能力市场按场景组织技能，常见分类包括：

- **办公效率**：文档处理、表格分析、邮件起草
- **设计创作**：信息图生成、UI 设计、社媒配图
- **数据分析**：数据清洗、可视化报表、统计建模
- **研究调研**：文献检索、竞品分析、深度研究
- **开发工具**：代码生成、API 文档、项目脚手架

### 关键词搜索

在顶部搜索框输入关键词（如"周报"、"infographic"、"PDF"），快速定位你需要的 Skill。

### 在对话中搜索

你也可以直接在对话中告诉 QoderWork 你想要什么能力：

> 帮我找一个能把网页内容转成 Markdown 笔记的 skill

QoderWork 会调用内置的 `find-skills` 能力搜索市场并推荐匹配结果。

## 安装 Skill

找到想要的 Skill 后，点击 **安装** 按钮即可一键安装。安装后的 Skill 会保存到 `~/.qoderwork/skills/` 目录，并在后续对话中自动识别和触发。

<Tip>
  安装后无需重启 QoderWork，Skill 立即可用。
</Tip>

## 管理已安装的 Skill

在能力市场中切换到 **已安装** 标签，可以查看当前已安装的所有技能：

- **查看详情**：点击 Skill 卡片查看描述、触发条件和使用说明
- **检查更新**：有新版本时会显示更新提示
- **卸载**：不再需要的 Skill 可以一键卸载

![技能市场已安装](/images/qoderwork-skill-marketplace-zh.png)

## 分享你的 Skill

如果你创建了实用的 Skill，可以通过共享链接分享给团队：

1. 在 **技能** 页面找到你创建的技能
2. 点击分享图标，系统生成专属共享链接
3. 将链接发送给同事，对方点击即可一键安装

<Note>
  共享链接有有效期（通常 24 小时），过期后需重新生成。想了解如何创建 Skill？请参阅[创建 Skill](/zh/qoderwork/skill-creation)。
</Note>

## 与技能页面的关系

能力市场是技能生态的发现与分发入口。关于技能的概念、使用方式和管理，请参阅[技能概览](/zh/qoderwork/skills)。关于自定义创建，请参阅[创建 Skill](/zh/qoderwork/skill-creation)。

## 下一步

<CardGroup cols={3}>
  <Card title="精选技能" icon="star" href="/zh/qoderwork/best-skills">
    官方与社区推荐的技能合集
  </Card>

  <Card title="创建技能" icon="wrench" href="/zh/qoderwork/skill-creation">
    把常用提示词固化为可复用技能
  </Card>

  <Card title="技能" icon="wand-sparkles" href="/zh/qoderwork/skills">
    通过技能扩展 QoderWork 的能力
  </Card>
</CardGroup>
