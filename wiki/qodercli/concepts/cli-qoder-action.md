# CLI Qoder Action — GitHub Actions 集成

> Qoder Action 是官方 GitHub Actions 组件（`QoderAI/qoder-action@v0`），把 Qoder CLI 搬进 GitHub 工作流，开箱提供**自动 PR 审查**与 **@qoder 交互式协作**两种能力。

## 概述

代码在 **GitHub Runner 上运行**（不上传到第三方），通过 `QODER_PERSONAL_ACCESS_TOKEN` 认证。

仓库：`https://github.com/QoderAI/qoder-action`

| 能力 | 触发方式 |
| --- | --- |
| **智能 PR 自动审查** | 创建 / 更新 Pull Request |
| **@qoder 随时响应** | 在任意 Issue / PR 评论里 `@qoder ...` |

审查覆盖代码缺陷、安全漏洞、测试覆盖率等问题，并且**尊重项目的代码规范、架构模式和业务逻辑**——这依赖仓库里的 `AGENTS.md`，见下文。

## 详细内容

### 方式一：`/setup-github`（推荐）

```shell
/setup-github
```

在 qoder 交互中执行，按引导完成全部配置。

### 方式二：手动配置四步

**1. 安装 GitHub App 并获取令牌**

1. 访问 `https://qoder.com/account/integrations`
2. 关联 Qoder 账户与 GitHub 账户，把 **qoderai** GitHub App 安装到目标仓库
3. 生成 Qoder Personal Access Token

> **已装过 qoderai 的仓库要额外检查一步**：访问 `https://github.com/settings/installations` 看 qoderai 是否有**权限升级请求**，有则授予。漏掉这步会表现为"装了但 Action 没反应"。

**2. 添加仓库 Secret**

仓库 `Settings > Secrets and variables > Actions` 添加 `QODER_PERSONAL_ACCESS_TOKEN`。

**3. 选择并安装工作流**

从 `https://github.com/QoderAI/qoder-action/tree/main/examples` 复制到仓库 `.github/workflows/`：

| 示例 | 作用 |
| --- | --- |
| **Code Review** | 自动分析 PR 的代码质量、测试覆盖、安全问题 |
| **Assistant**（`assistant.yml`） | 在 Issue / PR 中启用 `@qoder` 交互式对话 |

**4. 验证**

- Code Review——创建一个新 PR 等反馈
- Assistant——在任意 Issue / PR 评论 `@qoder 解释这段代码` 或 `@qoder 修复这个问题`

### 基本工作流写法

```yaml
- name: Run Qoder Code Review
  uses: QoderAI/qoder-action@v0
  with:
    qoder_personal_access_token: ${{ secrets.QODER_PERSONAL_ACCESS_TOKEN }}
    prompt: |
      /review-pr
      REPO:${{ github.repository }} PR_NUMBER:${{ github.event.pull_request.number }}
      OUTPUT_LANGUAGE: Chinese
```

三个要点：

- 输入参数是 `qoder_personal_access_token`
- **`prompt` 里可以直接写斜杠命令**（`/review-pr`）
- **自定义输出语言就在 `prompt` 里加 `OUTPUT_LANGUAGE:`**，不需要单独的 input

### 用 `AGENTS.md` 定义审查规则

仓库根目录的 `AGENTS.md` 会被 Qoder CLI **自动加载为上下文**，这是定制审查标准最有效的手段——比在 `prompt` 里堆要求更可维护，也对本地开发同时生效。

```markdown
# 项目代码审查规范

## 审查重点
- 所有数据库查询必须使用参数化查询，禁止字符串拼接
- API 接口必须进行权限验证
- 敏感信息（密码、token）不得硬编码或记录到日志
- 所有外部输入必须进行验证和清理

## 可以忽略的检查
- 测试文件（`*.test.js`、`*.spec.ts`）的代码重复检查
- 自动生成的文件（`generated/`、`dist/`）的代码风格问题
- Mock 数据文件的复杂度警告

## 团队约定
- 使用 async/await 而非 Promise.then()
- 组件命名使用 PascalCase
- 工具函数使用 camelCase
- 常量使用 UPPER_SNAKE_CASE
```

**"可以忽略的检查"那一节和"审查重点"同样重要**——不写就会收到大量测试文件与生成代码的噪音评论。`AGENTS.md` 的完整加载机制见 [[cli-memory-system]]。

### 按 PR 大小跳过以控制 Credits

大 PR 的审查消耗可观。官方给的成本闸门：

```yaml
steps:
  - name: Check PR Size
    id: check_size
    run: |
      LINES_CHANGED=$(jq .pull_request.additions < $GITHUB_EVENT_PATH)
      echo "代码变更行数: $LINES_CHANGED"
      if [ "$LINES_CHANGED" -gt 500 ]; then
        echo "skip=true" >> $GITHUB_OUTPUT
      else
        echo "skip=false" >> $GITHUB_OUTPUT
      fi

  - uses: QoderAI/qoder-action@v0
    if: steps.check_size.outputs.skip == 'false'
    # ... 其他配置
```

阈值 **500 行新增**是官方示例值，按团队实际 PR 分布调整。这是 CI 侧唯一的成本闸门——Action 里没有 `--max-credits` 那样的内建上限，见 [[cli-insights-usage]]。

### 与本地 `/review` 的关系

| | 本地 `/review` | Qoder Action |
| --- | --- | --- |
| 触发 | 手工 | PR 事件 / 评论 |
| 范围 | 工作区 / 分支 / 提交 | PR diff |
| 结果去向 | 终端 | PR 评论 |

**两者不互斥**：本地 `/review` 在推之前自查，Action 在 PR 上做团队级把关。见 [[cli-undo-restore]]。

需要安全维度的门禁（`--fail-on`）走 `qoder security scan --all`，见 [[cli-authentication]]。

### 更多资源

- Recipes 完整配置示例：`https://github.com/QoderAI/qoder-action/blob/main/docs/recipes.md`
- 问题反馈：`https://github.com/QoderAI/qoder-action/issues`

## 交叉引用

- [[cli-authentication]] — PAT 生成与 CI 认证；`security scan --all` 的 CI 门禁
- [[cli-memory-system]] — `AGENTS.md` 如何被自动加载为审查上下文
- [[cli-undo-restore]] — 本地 `/review` 与 Action 的分工
- [[cli-scripting]] — 非 GitHub 环境下用 `--print` 自建 CI 集成
- [[cli-insights-usage]] — Credits 消耗观测；Action 没有内建预算上限
- [[cli-cloud-remote]] — Cloud Agents 与 Qoder Action 的定位差异
- [[cli-command-system]] — `/setup-github`、`/review-pr` 的命令归属
- [[cli-reference-index]] — 子命令与 CI 相关参数速查

## 来源

- raw/qodercli/qoder-action.md [official-docs] 2026-08-15
- raw/qodercli/security.md [official-docs] 2026-08-15
