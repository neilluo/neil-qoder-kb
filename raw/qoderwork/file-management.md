# 结果查看

> 使用工作文件夹让 QoderWork 处理你的本地文件

QoderWork 可以直接读写你电脑上的文件——无需手动上传下载。但为了保护隐私和安全，所有文件访问都需要你明确授权。本页介绍如何使用"工作文件夹"功能来高效处理本地文件。

## 工作文件夹

"工作文件夹"是你授权 QoderWork 访问的本地目录。选定后，AI 可以读取该文件夹内的所有文件和子文件夹。这是 QoderWork 处理文件类任务的核心方式。

### 选择工作文件夹

<Steps>
  <Step title="发起新任务">
    点击 **+ 新任务** 创建对话。

    ![QoderWork 主窗口，左侧为导航侧边栏，右侧为新任务工作区](/images/qoderwork-sidebar-entry-zh.png)
  </Step>

  <Step title="选择文件夹">
    在输入框下方，点击 **在文件夹中工作**。系统会弹出文件选择器，选择你需要处理的文件夹。

    ![选择工作目录菜单展开，显示「选择目录」和「最近使用的目录」两项](/images/qoderwork-folder-menu-zh.png)
  </Step>

  <Step title="开始工作">
    选中后，输入框下方会显示文件夹名称。此时直接输入任务需求即可——AI 会自动读取文件夹中的内容。

    ![QoderWork 空状态界面，输入框下方显示已选中的工作目录路径 /Users/allisonli/Downloads](/images/qoderwork-folder-selected-zh.png)
  </Step>
</Steps>

<Tip>
  一个任务只能关联一个工作文件夹。如果需要处理不同文件夹中的文件，请分别创建新任务。
</Tip>

### 什么时候用工作文件夹

| 场景                | 推荐方式       |
| :---------------- | :--------- |
| 处理单个文件（如一份 PDF）   | 直接拖拽上传到对话中 |
| 处理多个相关文件（如一组报表）   | 使用工作文件夹    |
| 文件会持续增加（如每月添加新数据） | 使用工作文件夹    |
| 需要输出结果保存到指定位置     | 使用工作文件夹    |

## 文件安全

QoderWork 在文件操作上有严格的安全规则：

**只访问你授权的目录。** 如果任务需要访问其他位置的文件，QoderWork 会先征求你的许可。

**不会永久删除文件。** 即使你要求"删除文件"，QoderWork 也只会将文件移到系统回收站，而不是永久删除。

**文件内容不会永久存储。** 文件内容在处理时发送给 AI 模型进行理解和分析，但不会被永久保存在云端。

## 输入和输出

### 支持读取的文件类型

QoderWork 能读取几乎所有常见文件格式：

- **文档**：PDF、Word (.docx)、Markdown、纯文本、RTF
- **表格**：Excel (.xlsx/.xls)、CSV、TSV
- **图片**：PNG、JPG、SVG、GIF（支持 OCR 文字识别）
- **代码**：所有编程语言的源文件
- **演示**：PowerPoint (.pptx)
- **数据**：JSON、YAML、XML、SQL

### 支持输出的文件类型

QoderWork 能生成各种格式的文件：

- **文档**：Word (.docx)、PDF、Markdown、HTML
- **表格**：Excel (.xlsx)、CSV
- **演示**：PowerPoint (.pptx)
- **图片**：PNG、SVG
- **数据可视化**：交互式 HTML 报告
- **代码**：任意语言的代码文件
- **其他**：JSON、XML 等结构化数据

### 查看和获取输出

任务完成后，生成的文件会以卡片形式显示在对话中。你可以：

- 点击卡片直接在系统中打开文件
- 文件已保存在你的工作文件夹中，可以用 Finder / 资源管理器直接访问

## 文件夹组织建议

好的文件夹组织能显著提升 QoderWork 的工作效率。

### 一个文件夹一个主题

把同一类工作的文件放在一个文件夹里，不要混杂无关内容。

```plaintext
✅ 推荐
Desktop/Q1-销售报告/
├── 1月-销售数据.xlsx
├── 2月-销售数据.xlsx
├── 3月-销售数据.xlsx
└── 历史对比.xlsx

❌ 不推荐
Desktop/工作/
├── 1月-销售数据.xlsx
├── 周末旅行攻略.pdf
├── 猫的照片.jpg
└── 2月-销售数据.xlsx
```

### 清晰的文件命名

用日期或序号开头，让文件有自然的顺序：

```plaintext
✅ 推荐
2024-01-月度报告.xlsx
2024-02-月度报告.xlsx
2024-03-月度报告.xlsx

❌ 不推荐
报告.xlsx
报告(1).xlsx
新报告最终版.xlsx
```

### 保持格式统一

如果文件夹中的多个文件要一起处理（如合并多份报表），确保它们使用相同的格式和列名。QoderWork 对齐数据时，统一的格式能大幅提升准确性。

## 常见操作示例

### 批量读取并汇总

```plaintext
读取文件夹中所有 Excel 文件，
合并所有数据，按月份统计总销售额，
生成汇总表保存为"年度汇总.xlsx"
```

### 批量格式转换

```plaintext
将文件夹中所有 PDF 转换为 Word 格式，
保持原始排版和图片，
转换后的文件保存在同一文件夹中
```

### 按规则整理文件

```plaintext
扫描当前文件夹中的所有文件，
按文件类型自动创建子文件夹并归类：
图片 → images/
文档 → docs/
表格 → spreadsheets/
其他 → misc/
```

### 读取图片中的内容

```plaintext
读取文件夹中所有发票照片，
提取每张发票的日期、金额、商家信息，
汇总到一个 Excel 表格中
```

## 下一步

<CardGroup cols={3}>
  <Card title="新任务" icon="plus" href="/zh/qoderwork/new-task">
    创建新任务时如何选模型、工作台与扩展
  </Card>

  <Card title="专家套件" icon="briefcase" href="/zh/qoderwork/expert-kits">
    为特定领域工作启用专家套件
  </Card>

  <Card title="设计" icon="palette" href="/zh/qoderwork/design">
    在画布上以代码方式生成设计
  </Card>
</CardGroup>
