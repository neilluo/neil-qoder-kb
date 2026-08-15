# 访问 GitHub 仓库

> 把 GitHub 仓库作为 `github_repository` 资源挂载到 [[session]] 容器，让 Agent 直接读取、修改、提交代码并用 `gh` CLI 创建 Pull Request。

## 概述

创建 Session 时在 `resources[]` 中声明 `type:"github_repository"`，平台会自动 clone 仓库到容器路径。仓库资源归属与 Session 一致：Session 归档后挂载失效；**运行中不能替换仓库或改路径，需新建 Session**。

## 仓库资源字段

| 字段 | 必填 | 说明 |
|------|------|------|
| `type` | 是 | 固定 `"github_repository"` |
| `url` | 是 | 仓库 URL |
| `authorization_token` | 是（仅写入） | GitHub PAT，用于 clone 与 push；响应/查询**不回显** |
| `mount_path` | 否 | 克隆路径；省略时按仓库名推断。**2026-08-15 官方示例统一为 `/data/workspace/<repo>`**（沙箱 `WORK_DIR=/data`，旧建议 `/app/<repo>` 已失效） |
| `checkout` | 否 | git checkout 目标，如 `{"type":"branch","name":"main"}`；只在 `api/sessions/schemas.md` 与响应回显（`"checkout": null`）中出现，叙事页字段表已不列——仍可用，以 schema 为准 |

一次请求可挂载多个仓库到不同 `mount_path`，也可与 file / memory_store / vault 资源混用。Token 轮转/移除通过 `POST /sessions/{id}/resources/{resource_id}`（update-resource）。

## PR 工作流

容器已内置 `git` 与 `gh` CLI，平台用资源 `authorization_token` 自动配置 `GH_TOKEN`，无需手动导出。Agent 需启用 [[tools]] 的 `agent_toolset_20260401`（至少 `Bash`/`Read`/`Write`/`Edit`），流程：

```
cd /data/workspace/<repo> → git checkout -b <branch> → 改代码 + git commit
→ git push -u origin <branch>
→ gh pr create --base main --head <branch> --title "..." --body "..."
```

官方建议在 Agent 的 `system` 中明写仓库目录（例：「你的仓库目录是 `/data/workspace/your-repo`，所有 git 与 `gh` 操作都在该目录下执行」），并要求长任务每轮结束执行 `git status` 自检避免漏 commit。若 PAT 缺 `Pull requests: Read & Write`，`gh pr create` 会失败。

## 令牌权限（fine-grained PAT，最小权限）

| Agent 操作 | 所需权限 |
|-----------|---------|
| 克隆/读取私有仓库 | `Contents: Read` |
| 创建分支并推送 | `Contents: Read & Write` |
| 创建/评论 PR | `Pull requests: Read & Write` |
| 读取/创建 Issues | `Issues: Read` / `Read & Write` |
| 读取仓库元信息（必备） | `Metadata: Read` |

安全建议：勿把含 `resources` 的请求体/响应写入日志；任务后及时吊销 PAT、设短有效期；即使公开仓库也需传 PAT（建议只读短期）；组织开启 SSO 时 PAT 须先经 SSO 授权。

## 注意事项

- 使用完整 clone（无浅克隆开关）；超大 monorepo 建议拆分任务或用 [[file]] API 补充关键文件。
- 容器磁盘 24h 未活跃可能回收并按需重新克隆，**未提交/未上传的中间产物会丢失**（见 [[container-sandbox]]）；跨天产物请用 Files API 上传。
- submodule 需 Agent 执行 `git submodule update --init --recursive`（PAT 须覆盖所有 submodule）。
- Agent 不会自动 push，必须在消息中明确要求"push 分支/创建 PR"。
- **GHES（GitHub Enterprise Server）**：资源无专用配置字段（只有 `url`/`mount_path`/`authorization_token`），需自行确保 GHES 端点对外可达且 token 可用于该主机。
- PAT 过期/被吊销后 git/`gh` 返回 **401**；已挂载但未推送的修改可先让 Agent `git diff` 输出 patch 再用 Files API 上传备份，然后新建 Session 换新 PAT。
- 组织开启 SSO 时 PAT 必须先经 SSO 授权（Authorize）才能用于克隆；fork 私有仓/组织内部仓只需 `Contents: Read`。

## 交叉引用

- [[session]] — 资源挂载载体（创建时挂载资源）
- [[tools]] — 需启用 Bash/Read/Write/Edit；[[vault]] — 也可托管其他凭据
- [[container-sandbox]] — `WORK_DIR=/data` 与磁盘回收行为
- [[skill]] — 复用代码审查 / PR 创建等通用流程

## 来源

- raw/cloud-agents/github-repositories.md [official-docs] 2026-08-15
- raw/cloud-agents/api/sessions/schemas.md（github_repository resource）[official-docs] 2026-08-15
