# JetBrains 插件的数据库能力（@database）

> 插件独有能力：把 JetBrains IDE 已配置的数据库连接作为 AI 上下文，让 Qoder 基于**真实表结构**生成 SQL、审查 schema、生成代码，并在 Query Console 中直接执行。Qoder Desktop 没有等价能力。

## 概述

这条能力链之所以只存在于 JetBrains 插件，是因为它**寄生在宿主 IDE 的 Database 工具窗口之上**：连接管理、Query Console、方言识别都由 IDEA / DataGrip 提供，Qoder 只负责把 schema 转成上下文、把生成的 SQL 送回 Console 执行。Desktop 自带的数据库相关能力是 Quest 中的 Supabase 集成（面向云端 BaaS），并非「接管本机任意数据源」，两者不能互相替代。

对「用 Qoder 做 NL2SQL / 数据库设计」这类需求，JetBrains 插件（或 DataGrip + 插件）是目前唯一路径。

## 详细内容

### 前置条件

必须先在 JetBrains IDE 中把连接建好，Qoder 不负责建连接：

1. 打开 Database 工具窗口
2. 创建数据库连接
3. **测试连接正常**

（宿主侧配置参考 JetBrains 官方 database-tool-window 文档。）

### 三条使用路径

| 路径 | 入口 | 适用场景 |
|---|---|---|
| **Ask / Agent 中引用 `@database`** | 输入框「Add Context」→ `@database` → 选目标 Schema | 需要结合项目代码、设计文档的复杂问题 |
| **Query Console 内生成** | 打开 Console → `Ctrl + Shift + I` → 自然语言 → 回车 | 快速 NL2SQL、表结构微调；自动带上当前库 schema |
| **DataGrip 工具栏** | 顶部「...」→ 选 Qoder → 大头针固定；Console 中点 Qoder 按钮或 `Ctrl + Shift + I` | 纯数据库工作流（无代码工程） |

**上下文机制要点：**

- `@database` 添加进上下文的实际是**基于 schema 生成的 SQL 文件**（不是活连接）。
- 一个数据库有多个 schema 时，会生成**多个对应的 schema SQL 文件**。
- Qoder 自动把**数据库方言（dialect）以注释形式写入** schema，无需手动声明类型。
- 手动添加 SQL 文件到上下文时，需自行标注方言：文件内加 `-- dialect: mysql`，或在全局 `AGENTS.md` 中声明。

### 执行生成的 SQL

Ask 模式返回的 SQL 代码块**带执行按钮**，点击即执行。关键约束：

> Qoder 在**当前活跃的数据库 Query Console** 中执行 SQL —— 必须提前打开目标数据库的 Query Console，否则执行会落到错误的连接上或无法执行。

Agent 模式的典型闭环则是：加文档到上下文 → 自然语言描述需求 → 生成 SQL 文件 → 打开该文件执行。

### 斜杠指令固化常用操作

在「个人头像 → 个人设置 → 指令」中创建，会话框输入 `/` + 名称调用（详见 [[jb-ai-chat]]）：

| 指令 | 指令内容 |
|---|---|
| `/sql` | 基于当前数据库 schema 生成 SQL 语句 |
| `/db-review` | 审查数据库 schema，检查：命名规范、索引设计、数据类型、表关系 |
| `/mock-data` | 基于表结构生成 INSERT 测试数据 |

**省 token 技巧**：纯数据库指令（如 NL2SQL）可在指令开头加 `Don't scan project files!`，避免扫描项目文件、节省 token 并减少歧义。注意 **`AGENTS.md` 与 Rules 文件仍会被包含**，不受该指令影响。

### 让 AI 读懂遗留数据库：db-metadata.json

对命名不规范的遗留库（如 `tbl_yonghu` / `xin_bie` / `nian_ling` 这类拼音字段），在无法改动库结构时，用 JSON 标注文件补语义：

```json
{
  "type": "database",
  "description": "数据库表结构标注，以这里的定义为准",
  "tables": {
    "tbl_yonghu": {
      "label": "用户表",
      "description": "存储系统用户信息",
      "required": ["id", "xin_bie", "nian_ling", "gonghao"],
      "columns": {
        "xin_bie": {
          "label": "性别", "type": "char(2)",
          "description": "用户性别", "enum": ["男", "女"]
        },
        "gonghao": {
          "label": "工号", "type": "varchar(16)",
          "description": "用户的工号", "unique": true
        },
        "jiru_date": {
          "label": "加入时间", "type": "varchar(16)",
          "description": "用户加入的时间",
          "format": "date", "nullable": true
        }
      }
    }
  }
}
```

字段语义：`label`（业务名）、`description`（含义）、`required`（必填列表）、`type`、`enum`（枚举取值）、`unique`、`nullable`、`format`。

**用法**：添加 database schema 到上下文时，**同时添加这个 JSON**；Qoder 会以 JSON 中的定义为准理解表结构。这是遗留系统改造项目里性价比最高的一次性投入。

### 两个已知限制与对策

| 问题 | 表现 | 对策 |
|---|---|---|
| **表数量过多** | ERP / CRM 等大 schema 超出 Agent 上下文限制 | 把 schema 导出为多个 SQL 文件，按任务分批添加；只加与当前任务相关的表 |
| **方言歧义** | 手动加的 SQL 文件不知是哪种数据库 | 文件内 `-- dialect: mysql`，或在全局 `AGENTS.md` 声明 |

### 让生成结果符合规范

除了 `AGENTS.md`（放表命名规范、SQL Guideline、数据标注约定）与 [[desktop-rules]] 同源的 `.qoder/rules`，官方推荐**给出标准表结构样例**让 Qoder 照抄风格，例如把标准字段名、枚举含义、业务域、更新方式全部写进 COMMENT：

```sql
CREATE TABLE user_info (
    id INT COMMENT '用户ID (标准字段名: user_id, 主键)',
    status TINYINT COMMENT '状态 (标准字段名: status, 枚举值: 0-禁用 1-正常 2-冻结)',
    created_at DATETIME COMMENT '注册时间 (标准字段名: created_at, 账号创建时间)',
    PRIMARY KEY (id)
) COMMENT='用户基本信息表 | 标准表名: user_information | 业务域: 用户域 | 更新方式: 实时';
```

官方给出的设计规范要点（可直接作为 `/db-review` 的判据）：

- **命名**：描述性、建议单数形式；统一 snake_case 或 camelCase；不用缩写（`customer_address` 而非 `cust_addr`）；布尔字段加 `is_` / `has_` 前缀。
- **结构**：每表有明确主键（`id` 或 `table_name_id`）；外键命名指向明确（`user_id`）；带 `created_at` / `updated_at`。
- **注释**：表注释说明用途，字段注释说明含义 / 取值范围 / 单位，枚举值逐一说明。
- **类型**：避免全用 VARCHAR；设合理长度；明确 NULL 策略与默认值。

## 交叉引用

- [[jb-plugin]] — 插件形态、支持的 IDE（含 DataGrip）与设置分层
- [[jb-ai-chat]] — `@database` 所依赖的 Ask / Agent 通道与斜杠指令创建入口
- [[jb-vs-desktop]] — 数据库能力在插件 / Desktop 间的差异边界
- [[jb-quickstart]] — 装好插件后启用数据库能力的顺序
- [[desktop-rules]] — 与 `.qoder/rules` 同源的规则机制，用于约束 SQL 生成风格
- [[desktop-quest]] — Desktop 侧的数据库相关入口是 Quest 的 Supabase 集成（定位不同）

## 来源

- raw/qoderplugin/database.md [official-docs] 2026-08-15
- raw/qoderplugin/settings.md [official-docs] 2026-08-15
- 「Desktop 无等价 @database 能力」：基于 raw/qoderdesktop/** 中仅见 Quest Supabase 集成、未见数据源上下文能力 [inferred] 2026-08-15
