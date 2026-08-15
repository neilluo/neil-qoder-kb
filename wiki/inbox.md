# Inbox — 来源状态机

> **Karpathy LLM Wiki 角色**：本文件是 Raw Sources 层的索引与状态机。
> **写入优先红线**：收到任何更新的第一个动作就是在这里登记 pending。
>
> 格式：`[status] date | type | title | raw-file | wiki-pages`
> 状态机：pending → processing → done

## Pending（待处理）

<!-- 新来源在此登记 -->

## Processing（处理中）

<!-- 正在蒸馏的来源移到这里 -->

## Done（已完成）

- [done] 2026-08-15 | verified-by-api | **7 项遗留待澄清的 API 实测**：5 项完全定案——networking 能力完好（不传也回显默认值）、`memory_store_ids` 400 硬拒、`managed_tool_config.enabled_tools` 真存在且枚举恰好 3 个（无 update/get）、Forward 分页存在四种信封、Canvas 属 Desktop 误归且 Tracker 是改名为 `Task*`；2 项部分定案（Webhook 签名基础设施证实活跃但签名头无法验证、SAT 网关层存在但交换端点不可探）。额外发现：**文档的 401 信封声明是错的**（实际返网关格式 `{code,message,timestamp}`）、未文档化的 501 `feature_not_available` 与 `POST /cloud/vaults/{id}` 端点、Webhook 事件目录比文档多 9 个（含 `session.status_run_failed`）；并推翻了 3 条“从文档缺失推结论”的 `[inferred]` | api.qoder.com/api/v1（实测，非文档） | api-conventions / environment / webhook / session / vault / agent / forward-mode / cli-canvas-system / cli-task-tracker

- [done] 2026-08-15 | official-docs | **curation 规则彻底去除动词级筛选**（raw 430→488）：上轮“逐页核实无唯一语义”的声称被实测证伪——`DELETE /forward/templates/{id}` 返 405，`archive` 才是唯一移除路径；且 vaults/sessions/environments/memory-stores 同时有 delete 和 archive（硬删 vs 软删差异即关键知识）。现仅跳 `events/` 限时活动页，补回 58 页 get/update/delete/archive | raw/cloud-agents/api/**（+58 页） | wiki/cloud-agents/**（3 个互斥白名单并行 Job）

- [done] 2026-08-15 | official-docs | **curation 规则修正 + 补回 81 个被误杀的 API 端点**（raw 349→430）：原规则白名单式只留 schemas/create/list，误杀了 SSE 主链路（stream-events/send-event）、resources 挂载（取代 memory_store_ids）、自托管 Work 队列全协议、files 上传下载、Memory 脱敏、Skill 版本、Vault 凭据、Forward 渠道配对与 effective config 等；现改为黑名单式（仅跳 get/update/delete/archive），剩余 64 页已逐页核实无唯一语义 | raw/cloud-agents/api/**（+81 页） | wiki/cloud-agents/**（四个并行 Job 靠逐文件白名单互斥同命名空间内并行）

- [done] 2026-08-15 | official-docs | **覆盖率审计收口**：发现 51 个 raw 页无人引用，根因分三类（来源行缩写导致不可机器追溯 / 字段级内容真缺失 / 排任务时漏派）；附带修正 Skill 绑定上限（≤10→20 硬上限）、解除 packages 3vs6 矛盾、确认 memory_store_ids 废弃、定性 SAT 仍未被官方文档化 | raw/cloud-agents/api/**（49 页） | wiki/cloud-agents/**（17 页）+ scripts/lint-wiki.py（7→9 维）

- [done] 2026-08-15 | official-docs | **官网文档站重构后全量重建（raw 88→349，wiki 90→199）**：① 切换到 llms.txt + 链接闭包双轨发现，`.md` 后缀直出 Markdown；② qodercli 路径 `zh/qodercli/*`→`zh/cli/*`、17→68 页；③ qoderdesktop `zh/qoderdesktop/*`→`desktop/*`+`user-guide/*`、8→52 页；④ 新增 6 个命名空间：release-notes / product-series / account / qoderplugin / mobile / qodercli-sdk；⑤ QoderWork 已从 llms.txt 除名，靠链接闭包找回 33 页；⑥ CLI SDK cloud-agent 缺页同样靠闭包找回 | docs.qoder.com（llms.txt + 链接闭包，raw/MANIFEST.tsv 记录 430 条来源） | wiki/**（+109 页；lint P0/P1/P2 均 0）

- [done] 2026-08-15 | official-docs | Cloud Agents 增量：SSE 初始连接行为破坏性变更（2026-08-24 生效）、Webhook 事件目录收窄为 14 个、`WORK_DIR` 由 `/app` 改为 `/data`、Skill 大小矛盾解除（统一 50MB）、新增计费与自然语言定时任务 | raw/cloud-agents/**（84 页） | wiki/cloud-agents/**（33→35 页）

- [done] 2026-08-15 | official-docs | 13 个源页已 404 的 raw 文件归档到 `raw/_archive/`（非删除），10 个 wiki 页的引用路径同步重写，provenance 未断 | raw/_archive/** | wiki/qodercli/** + wiki/qoderdesktop/** + wiki/qoderwake/** + wiki/qoderwork/**

- [done] 2026-07-21 | official-docs | Cloud Agents 大规模改版全量重导入（14 现有页重写 + outcomes 下线 + 新增 Dreams/Deployment/Forward Mode/Webhooks/GitHub/IP/Models/自托管环境/API约定；wiki 20→33 页） | raw/cloud-agents/*.md（19 叙事 + 28 精选 API = 47 页，删除 outcomes.md） | wiki/cloud-agents/**（12 新页 + 20 页重编译 + index/SCHEMA 更新，0 断链）

- [done] 2026-06-30 | reverse-engineering | 安装产物逆向分析——知识库深度扩展（13 新页） | 本地 ~/.qoderwake/ + ~/.qoder/ | wiki/qoderwake/concepts/waker-tool-guard + waker-hook-lifecycle + waker-data-model + qmind-knowledge + waker-trigger-plugins + waker-identity-system + waker-plugin-system + waker-observability + wiki/qoderwake/entities/waker-daemon + wiki/qodercli/concepts/cli-cron-system + cli-goal-system + cli-task-tracker + cli-canvas-system

- [done] 2026-06-28 | verified-by-api | QoderCLI 斜杠命令实测验证（文档 16 命令，实测 47 命令，Claude Code 94%覆盖） | raw/qodercli/commands.md | wiki/qodercli/concepts/cli-command-system.md

- [done] 2026-06-28 | official-docs | Qoder Desktop Hooks 导入（docs.qoder.com/zh/extensions/hooks） | raw/qoderdesktop/hooks.md | wiki/qoderdesktop/concepts/desktop-hook-system.md

- [done] 2026-06-28 | official-docs | Qoder Desktop 全量导入（docs.qoder.com/zh 主站 6个页面 → 6 raw + 5 wiki） | raw/qoderdesktop/*.md | wiki/qoderdesktop/entities/* + wiki/qoderdesktop/concepts/* + wiki/qoderdesktop/guides/*

- [done] 2026-06-28 | official-docs | QoderWork 全量导入（docs.qoder.com/zh/qoderwork 7个页面 → 7 raw + 8 wiki） | raw/qoderwork/*.md | wiki/qoderwork/entities/* + wiki/qoderwork/concepts/* + wiki/qoderwork/guides/* + wiki/qoderwork/comparisons/*

- [done] 2026-06-28 | verified-by-api | QoderCLI Hooks 实测修正（官网文档仅 4 事件，实测 30 事件 + 5 Handler） | raw/qodercli/hooks.md | wiki/qodercli/concepts/cli-hook-system.md

- [done] 2026-06-28 | official-docs | QoderCLI 全量导入（16个 Web 页面 → 12个 raw + 14个 wiki） | raw/qodercli/*.md | wiki/qodercli/entities/* + wiki/qodercli/concepts/* + wiki/qodercli/guides/* + wiki/qodercli/comparisons/*

- [done] 2026-06-28 | official-docs | QoderWake 全量导入（8个 raw 文件） | raw/qoderwake/*.md | wiki/qoderwake/entities/* + wiki/qoderwake/concepts/* + wiki/qoderwake/guides/* + wiki/qoderwake/comparisons/*
- [done] 2026-06-21 | official-docs | 初始全量导入（15个raw文件） | raw/cloud-agents/*.md | wiki/cloud-agents/entities/* + wiki/cloud-agents/concepts/* + wiki/cloud-agents/guides/* + wiki/cloud-agents/comparisons/*
