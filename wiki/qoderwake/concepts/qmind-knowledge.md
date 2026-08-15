# QMind 知识引擎

> QoderWake 的内部知识管理系统，通过提案-审计-变更三阶段流程和 OCC（乐观并发控制）实现数字员工知识的协作编辑与版本化治理。

## 概述

QMind 是 QoderWake 内置的知识引擎，管理数字员工的 Notebook（知识库）。与简单的 Memory 记忆系统不同，QMind 提供了完整的知识生命周期管理：绑定、提案、审计、编辑锁、幂等变更。

其设计理念借鉴了 Git 的 proposal → commit 模型：**任何知识变更都先经过提案和审计，再正式生效**。

## 官方文档校验（2026-08-15）

官方在 2026-08 新增了 `knowledge-base.md`（「知识库」）页面。用它逐条校验本页原本靠逆向得到的结论：

| 逆向结论 | 官方是否证实 | 结果 |
|----------|--------------|------|
| **Notebook** 是知识库的内部术语 | ✅ `manage-wakers.md` 明确写「绑定或解绑 **Notebook**」，`troubleshooting.md` 多处使用该词 | 升 **[official-docs]** |
| Waker 与 Notebook 存在绑定关系（`qmind_knowledge_bindings`） | ✅ 「每个 Waker 都可以绑定**一个或多个**知识库」；Waker 详情页有「知识库」页用于绑定/解绑，状态显示「已连接」 | 升 **[official-docs]**（关系存在；表名与字段仍为逆向） |
| QMind 管的是**结构化**知识而非纯文本 | ✅ 官方「知识卡片」= 从资料抽取的**原子知识单元**，含核心定义、来源引用与「包含知识」关联关系 | 升 **[official-docs]** |
| Evidence-driven（变更须携带证据来源） | ⚠️ 部分证实：知识卡片确实「含来源引用」，回答中「自动标注知识引用」；但官方未提及 `evidence_json` 或写入侧的证据强制 | 读取侧 [official-docs]，写入侧保持 [reverse-engineering] |
| 存在编辑会话 / 编辑锁（`qmind_source_edit_sessions`） | ⚠️ 部分证实：官方说 ≤1 MB 的 Markdown「**支持在线编辑，保存后立即重新渲染**」，说明确有编辑通道 | 编辑能力 [official-docs]，OCC 锁机制保持 [reverse-engineering] |
| Proposal → Audit → Commit 三阶段流程 | ❌ 官方完全未提及提案、审计、幂等键 | 保持 **[reverse-engineering]** |

### 一处需要辨析的「三档权限」

逆向读到的 `binding_type`（读/写/管理）与官方文档里的三档权限**不是同一个东西**：

| | 主体 → 客体 | 三档 |
|---|---|---|
| 官方「分享与协作」 | **人（协作者）** → 知识库 | 可查看 / 可编辑 / 可管理 |
| 逆向 `binding_type` | **Waker** → Notebook | 读 / 写 / 管理 |

两者档位名称高度相似，容易混淆。官方文档中 **Waker 侧只描述了「绑定/解绑」这一个动作，没有暴露 Waker 对知识库的读写分级**。因此 `binding_type` 的三档取值仍属逆向推断，不排除数据库字段被人-知识库权限复用。 [disputed] —— 官方：Waker 绑定无分级；逆向：`binding_type` 字段存在读/写/管理三值。

## 详细内容

### 数据模型（5 张核心表）

#### 1. qmind_knowledge_bindings

Waker 与 Notebook 的绑定关系（关系本身已由官方证实，字段为逆向）：

| 字段 | 说明 |
|------|------|
| agent_id | 数字员工 ID |
| notebook_id | 绑定的知识库 ID |
| binding_type | 绑定类型（读/写/管理） [disputed]，见上方辨析 |

> 官方补充的行为细节：**解绑只停止该 Waker 使用知识库，不会删除知识库及其资料**；解绑前应确认没有任务或流程依赖。 [official-docs]

#### 2. qmind_knowledge_action_proposals

知识变更提案（核心表）：

| 字段 | 说明 |
|------|------|
| type | 变更类型 |
| operation | 操作（create/update/delete） |
| evidence_json | 支撑证据（JSON 格式） |
| reason | 变更理由 |
| status | 状态（pending/approved/rejected/committed） |
| committed_at | 提交时间 |

#### 3. qmind_knowledge_action_audits

知识操作审计日志：

| 字段 | 说明 |
|------|------|
| action | 操作动作 |
| status | 执行结果 |
| error_code | 失败原因码 |
| created_at | 记录时间 |

#### 4. qmind_source_edit_sessions

OCC 编辑会话（乐观并发控制）：

| 字段 | 说明 |
|------|------|
| base_content_hash | 基准内容哈希（版本锁） |
| expires_at | 编辑锁过期时间 |
| editor_id | 编辑者 ID |

工作原理：
1. 开启编辑会话时记录当前内容 hash
2. 提交时对比 hash —— 若不一致说明有并发修改，拒绝提交
3. 编辑锁有超时机制防止死锁

#### 5. qmind_knowledge_mutations

幂等变更记录：

| 字段 | 说明 |
|------|------|
| scope | 变更作用域 |
| idempotency_key | 幂等键（防重复执行） |
| input_hash | 输入内容哈希 |
| expires_at | 变更记录过期时间 |

### 知识变更流程

```
Agent 产出新知识
  ↓
创建 Proposal（附 evidence_json + reason）
  ↓
Audit 记录操作日志
  ↓
检查 OCC（base_content_hash 匹配？）
  ├─ 匹配 → 提交变更（status=committed）
  └─ 不匹配 → 拒绝（需基于最新版本重试）
  ↓
Mutation 记录（幂等键防重复）
  ↓
Knowledge 正式生效
```

### 官方文档披露的产品层能力（逆向未覆盖）

这些能力在数据库 schema 中看不出来，只有官方文档写明：

| 能力 | 说明 |
|------|------|
| **资料 / 卡片 两层结构** | 资料层保存导入原文（树状组织，编译前内容不丢失），卡片层是编译产物 |
| **知识编译** | 把原始资料凝练为「LLM Wiki 知识卡片」，编译时显示进度与统计 |
| **导入来源** | 本地文件（PDF / Office / Markdown / TXT / CSV / HTML / SVG / 图片）+ 公开 URL（带实时去重提示） |
| **知识检索** | 可直接向知识库提问，回答自动标注引用；点引用后右侧切到 Knowledge 标签展示知识卡详情 |
| **知识库定时任务** | 三类：**编译** / **知识检查**（发现缺失或待补内容）/ **数据源刷新**；计划时间支持间隔、每小时、每天、每周、每月 |
| **分享协作** | 按邮箱添加协作者，设置可查看 / 可编辑 / 可管理；被分享者在「与我共享的」看到 |
| **大文件限制** | Markdown > 1 MB 不在线渲染，仅提供下载入口 |

以上均为 [official-docs] 2026-08-15。

> 「知识检查」定时任务值得注意：它是官方给出的**知识质量维护机制**，与逆向发现的 Proposal/Audit 审计链目标一致（都在防止知识腐化），但实现路径不同 —— 一个是定时巡检，一个是变更前置审计。二者可能并存。 [inferred]

### 设计亮点

1. **Evidence-driven**：每个知识变更必须携带证据（evidence_json），防止 LLM 幻觉污染知识库
2. **OCC 版本控制**：借鉴 [[occ-versioning]]，多 Agent 并发编辑知识时不丢数据
3. **审计链完整**：每次操作都有 audit 记录，可追溯任何知识的变更历史
4. **幂等保护**：idempotency_key 确保网络重试不会产生重复变更
5. **过期机制**：编辑锁和变更记录都有 TTL，防止资源泄漏

### 与其他记忆系统对比

| 维度 | QMind 知识引擎 | Waker Memory | Cloud Agents Memory Store |
|------|---------------|--------------|--------------------------|
| 定位 | 结构化知识管理 | 经验记忆沉淀 | 跨 Session KV 存储 |
| 变更控制 | Proposal + OCC | 直接写入 | 版本号控制 |
| 审计 | 完整审计链 | 无 | 无 |
| 并发 | OCC 编辑锁 | 无（单 Agent） | OCC（version 字段） |
| 持久性 | SQLite + Notebook | agent.sqlite | 云端持久化 |

## 交叉引用

- [[waker-memory]] — Waker 的经验记忆系统（与 QMind 互补）
- [[occ-versioning]] — Cloud Agents 中的 OCC 机制（QMind 借鉴此设计）
- [[memory-store]] — Cloud Agents 的 Memory Store API
- [[cli-memory-system]] — QoderCLI 的记忆系统（自动记忆 + AGENTS.md）
- [[desktop-knowledge-engine]] — Desktop 的知识引擎（Repo Wiki + 知识卡片）

## 来源

- raw/qoderwake/knowledge-base.md [official-docs] 2026-08-15（Notebook 术语、Waker 绑定、知识卡片结构、编译、检索、定时任务、分享权限）
- raw/qoderwake/manage-wakers.md [official-docs] 2026-08-15（绑定/解绑入口、「已连接」状态、解绑语义）
- raw/qoderwake/troubleshooting.md [official-docs] 2026-08-15（Notebook 排障路径、共享 Notebook 协作者权限）
- ~/.qoderwake/data/store/qoderwake.sqlite（qmind_* 5 张表 schema） [reverse-engineering] 2026-06-30
- Output Style 文件中的记忆防幻觉规则 [reverse-engineering] 2026-06-30
- **待澄清**：官方文档未提及 `qmind_knowledge_action_proposals` / `_audits` / `_mutations` 三张表对应的产品功能入口，无法判断这套流程是内部机制还是已废弃设计
