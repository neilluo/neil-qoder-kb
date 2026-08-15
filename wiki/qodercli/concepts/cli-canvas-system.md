# Canvas 与 Recipes 系统（Qoder Desktop 能力，非 CLI 能力）

> Canvas 是**活跃维护中**的可视化渲染系统（本机 SDK 与 recipes 于 2026-08-14 刷新），但它属于 **Qoder Desktop**，**不属于 QoderCLI**。CLI 1.0.16 二进制中没有任何 Canvas 实现。本页原先把它归入 CLI，属**产品归属误判**，2026-08-15 本机复核后已更正。

## 概述

Canvas 让 Agent 生成 `.canvas.tsx` 文件，在 Qoder Desktop 的 Canvas 预览面板中渲染；内置多个 Recipe（配方）作为常见输出形态的参考模板。

> **归属更正 [reverse-engineering] 2026-08-15**：官方 CLI 文档全集（68 页）对 `canvas` 零命中，这个零命中是**正确且预期的**——Canvas 从来不是 CLI 能力，因此 CLI 文档理应不写它。原先据此推断的「疑似已下线」结论**已被本机证据推翻**：能力活着，只是产品线归错了。

### 判定结论

| 问题 | 结论 | 依据 |
| --- | --- | --- |
| Canvas 能力是否已下线？ | **否，活跃维护中** | `~/.qoder/canvas/` 下 SDK、recipes、kanban 全部 mtime 为 2026-08-14 13:21 |
| 是否属于 QoderCLI？ | **否** | CLI 1.0.16 二进制对 `canvas-sdk-version`、`canvas/recipes`、`.canvas.tsx`、`CanvasService`、`"/canvas"` **全部 0 命中** |
| 属于哪个产品？ | **Qoder Desktop** | `canvas-sdk-version` 字符串出现在 Desktop 的 Electron shared process 包里 |
| CLI 是否有 `/canvas` 斜杠命令？ | **无证据** | 二进制中 `"/canvas"` 与 `'/canvas'` 均 0 命中；`qodercli --help` 无 canvas 相关项 |

### 误判根因：`~/.qoder/` 是 Desktop 与 CLI **共享**的家目录

这是本次复核最重要的教训。`~/.qoder/` 同时容纳两个产品的数据，仅凭「路径在 `~/.qoder/` 下」**不能**推断能力归属：

| 目录 | 归属 |
| --- | --- |
| `~/.qoder/bin/qodercli/` | QoderCLI（多版本二进制） |
| `~/.qoder/canvas/` | **Qoder Desktop**（Canvas SDK 与 recipes） |
| `~/.qoder/extensions/` | **Qoder Desktop**（VS Code 式 IDE 扩展，如 ms-python、plantuml） |

早期逆向看到 `~/.qoder/canvas/` 便归入 CLI，即由此致误。

## 详细内容

### 目录结构（2026-08-15 实测）

```
~/.qoder/canvas/
├── canvas-sdk-version            # SDK 版本指纹（sha256），Desktop 用它做 provision 校验
├── recipes/                      # 7 个配方（含 1 个用户自建）
├── canvases/
│   └── .managed-format-viewers.json
├── kanban/                       # Desktop 的 kanban Canvas 面板
│   ├── index.canvas.tsx
│   ├── index.canvas.data.json
│   ├── index.canvas.status.json  # {"status": "ready"}
│   └── scripts/index.mjs
└── sdk/                          # 16 个 *.d.ts 类型声明
```

### 内置 Recipes（实测 7 个，原页面记录的 4 个已过时）

| Recipe | 分类 | 用途 |
| --- | --- | --- |
| `code-review.recipe.md` | engineering | 单页代码审查（摘要 + 分级评论 + 完整 diff + 内联 AI 修复动作） |
| `design-system.recipe.md` | design | 设计系统 / 风格指南 / token 目录预览 |
| `format-viewer.recipe.md` | — | 通过 `<CanvasFormatViewer>` 嵌入已 provision 的格式查看器 |
| `presentation.recipe.md` | — | 演示文稿式输出 |
| `report.recipe.md` | — | 报告式输出 |
| `sequence-diagram.recipe.md` | — | 序列图 |
| `harness-findings-report.recipe.md` | — | **非官方**：mtime 2026-07-21，与官方批次（2026-08-14 13:21）不同，判断为用户自建 |

`recipes/index.md` 明确 recipe 的定位：「prompt/layout 参考，不是运行时 SDK 模块，也不是视觉权威」，且要求**至多选一个**、不匹配就不选。

### SDK 与类型检查约束

`.canvas.tsx` 从 `qoder/canvas` 导入组件与 hooks（实测 `kanban/index.canvas.tsx` 导入 `Row`、`Stack`、`Text`、`useCanvasAction`、`useCanvasState`、`useHostTheme`、`useLocalizedText`）。

`recipes/index.md` 的 **Post-Write Validation** 规定：写完 `.canvas.tsx` 后，宿主提供的 `Canvas TypeScript check` 结果是**强制**的；有诊断必须修复后才能给最终答复；宿主不可用时才退化为本地 `tsc --noEmit`。「宿主（host）」一词进一步印证渲染方是 Desktop 而非 CLI。

### 关键区分：Desktop 的 canvas kanban ≠ CLI 的 `/kanban`

两者同名不同物，**不可混淆**：

| 维度 | Desktop canvas kanban | CLI `/kanban` |
| --- | --- | --- |
| 实现 | `~/.qoder/canvas/kanban/index.canvas.tsx` | CLI 二进制内置面板 |
| 数据来源 | 本地会话（字段含 `taskId`、`sessionId`、`workspace`、`sessionFile`） | **远端 kanban 后端**，查询 `${baseUrl}/api/kanban` |
| 配置 | Desktop provision | `settings.json` 的 `kanban.baseUrl` / `owner` / `defaultProduct` / `defaultOwner` |

详见 [[cli-task-tracker]]。

## 交叉引用

- [[desktop-editor]] — Desktop IDE 中 Canvas 预览面板的入口（Canvas 的真正归属产品）
- [[cli-task-tracker]] — CLI `/kanban` 的远端后端语义，与本页 canvas kanban 同名不同物
- [[cli-reference-index]] — 官方斜杠命令全表（其中**没有** `/canvas`，与本页结论一致）
- [[cli-command-system]] — 斜杠命令体系（Canvas 不在其中）
- [[cli-skill]] — Skill 的 SKILL.md 定义机制
- [[cli-output-styles]] — CLI 侧官方承认的输出定制能力，与 Canvas 的定位差异

## 来源

- ~/.qoder/canvas/ 目录结构与 mtime 2026-08-14 13:21（recipes/ 7 文件、sdk/ 16 个 .d.ts、kanban/、canvas-sdk-version） [reverse-engineering] 2026-08-15
- ~/.qoder/canvas/recipes/index.md（recipe 定位、选择规则、Post-Write Validation 强制类型检查） [reverse-engineering] 2026-08-15
- ~/.qoder/canvas/kanban/index.canvas.tsx（从 qoder/canvas 导入 useCanvasAction/useCanvasState/useHostTheme；字段 taskId/sessionId/workspace/sessionFile） [reverse-engineering] 2026-08-15
- ~/.qoder/bin/qodercli/qodercli-1.0.16 对 canvas-sdk-version / canvas/recipes / .canvas.tsx / CanvasService / "/canvas" 全部 0 命中（CLI 无 Canvas 实现） [reverse-engineering] 2026-08-15
- ~/.qoder/bin/qodercli/qodercli-1.0.16 偏移 70633228 处唯一的 CANVAS 字符串为 HTML 块级标签清单（"BLOCKQUOTE","BODY","CANVAS","CENTER"），属无关同名物 [reverse-engineering] 2026-08-15
- /Applications/Qoder.app/Contents/Resources/app/out/vs/code/electron-utility/sharedProcess/sharedProcessMain.js 内含 canvas-sdk-version 字符串（证明 Desktop provision 并拥有 ~/.qoder/canvas/） [reverse-engineering] 2026-08-15
- raw/qodercli/ 全集 68 页 `canvas` 关键字零命中（与「Canvas 非 CLI 能力」结论一致，非下线证据） [official-docs] 2026-08-15
