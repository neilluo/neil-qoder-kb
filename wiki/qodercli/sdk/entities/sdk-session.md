# SDK 会话：控制、持久化与回滚

> SDK 会话由 session_id 标识，可恢复 / 续接 / 分叉；历史既能落 CLI 本地目录，也能通过 `SessionStore` 写进宿主自己的数据库；配合文件 checkpoint 还能把本轮文件改动整体 rewind。

## 概述

会话是 SDK 里"一段可恢复的对话 + 其文件改动轨迹"。控制层面靠 4 个 options（`sessionId` / `resume` / `continue` / `forkSession`）；持久化层面有两条路：默认写 CLI 本地用户数据目录，或注入外置 `SessionStore` 实现跨机器恢复；回滚层面靠 `enableFileCheckpointing` + `rewindFiles()`。

三者有明确互斥关系：**外置会话存储不能与文件 checkpoint 同时使用**。

本页描述的是**本地后端**的会话；Cloud Agent runtime 下会话是服务端实体，本节的四个控制字段与持久化、回滚机制**全部不适用**（见下文「云端 session 与本地 session 的生命周期差异」与 [[sdk-cloud-agent]]）。

## 详细内容

### 会话控制 4 个字段

| 字段（TS / Python） | 类型 | 行为 |
| --- | --- | --- |
| `sessionId` / `session_id` | string | 单独使用：用这个 UUID 新建会话；与 fork 同用：作为分叉后新会话的 ID |
| `resume` / `resume` | string | 要恢复的 session ID |
| `continue` / `continue_conversation` | boolean | `true` 恢复最近一次会话 |
| `forkSession` / `fork_session` | boolean | 配合 `resume`，分叉出新会话而不是接续原会话 |
| `resumeSessionAt`（TS） | string | 从指定 message UUID 处恢复 |
| `persistSession`（TS） | boolean | 默认 `true`；设 `sessionStore` 时**不能**为 `false` |

`resume` 和 `continue` 不要同时传。

### 拿到 session_id 的两个位置

```typescript
for await (const msg of q) {
  if (msg.type === 'system' && msg.subtype === 'init') {
    console.log(msg.session_id);            // 握手后立刻可用
  } else if (msg.type === 'result') {
    console.log(msg.session_id);            // 结束时再确认一次
  }
}
```

Python 中 `SystemMessage` 的字段在 `msg.data["session_id"]`；`ResultMessage.session_id` 同名。

用户数据目录（本地 transcript 落盘位置）通过 `options.env` 的 `QODER_CONFIG_DIR` 改写，适合给每个租户 / 每个 CI job 隔离目录。

### 外置会话存储 `SessionStore`（SDK 独有）

把会话历史镜像到宿主自己的存储，从而让**另一台机器**恢复同一会话。SDK 提供 `InMemorySessionStore` 仅用于验证接线，生产必须自己实现。

```typescript
type SessionKey = {
  projectKey: string;   // 由 cwd 推导
  sessionId: string;    // 会话 UUID
  subpath?: string;     // 子代理 transcript，如 "subagents/agent-<id>"
};

type SessionStoreEntry = {
  type: string;
  uuid?: string;
  timestamp?: string;
  [key: string]: unknown;   // 不透明 transcript 行，不要解析语义
};

interface SessionStore {
  append(key: SessionKey, entries: SessionStoreEntry[]): Promise<void>;  // 必需
  load(key: SessionKey): Promise<SessionStoreEntry[] | null>;            // 必需
  listSessions?(projectKey: string): Promise<Array<{ sessionId: string; mtime: number }>>;
  delete?(key: SessionKey): Promise<void>;
  listSubkeys?(key: Omit<SessionKey, 'subpath'>): Promise<string[]>;
}
```

Python 侧是 `SessionKey` / `SessionStoreEntry` / `SessionStoreListEntry` TypedDict 加 `SessionStore` Protocol，字段名为 `project_key` / `session_id` / `subpath`，方法名为 `list_sessions` / `delete` / `list_subkeys`。

**实现哪些方法解锁哪些能力**：

| 方法 | 解锁能力 |
| --- | --- |
| `append` + `load` | 历史镜像 + 按 session ID 恢复（**必需**） |
| `listSessions` | 恢复"最近一次会话"（`continue`） |
| `delete` | 删除会话 |
| `listSubkeys` | 完整恢复子 Agent transcript |

**实现检查清单**：保持追加顺序；隔离不同 key；`append` 做成幂等；`mtime` 返回 Unix 毫秒且只返回主会话；`delete` 级联删除子代理 transcript；`listSubkeys` 只返回相对标识（拒绝 `.` / `..`，防路径穿越）；串行化并发写入。Conformance 测试 TS 在 SDK 仓库，Python 在 `qoder_agent_sdk.testing` 的 `run_session_store_conformance`。

**外置存储管理函数**（TS 通过 `sessionStore` 选项调用，Python 把 store 作第一个参数）：

| TypeScript | Python |
| --- | --- |
| `listSessions` | `list_sessions_from_store` |
| `getSessionInfo` | `get_session_info_from_store` |
| `getSessionMessages` | `get_session_messages_from_store` |
| `listSubagents` | `list_subagents_from_store` |
| `getSubagentMessages` | `get_subagent_messages_from_store` |
| `renameSession` | `rename_session_via_store` |
| `tagSession` | `tag_session_via_store` |
| `forkSession` | `fork_session_via_store` |
| `deleteSession` | `delete_session_via_store` |
| `importSessionToStore` | `import_session_to_store` |

**运维语义与硬约束**：

- 写入是**尽力而为**：失败发 `system/mirror_error`（TS）/ `SDKMirrorErrorMessage`（Python），**不中断对话**——所以必须自己监听这个消息。
- `loadTimeoutMs` / `load_timeout_ms` 默认 `60000`，恢复时每次读取的超时。
- `sessionStoreFlush` / `session_store_flush` 默认 `batched`，可设 `eager` 换取更低丢失窗口。
- **不能同用**：文件 checkpoint、自定义 transport、experimental Cloud Agent runtime（Cloud 会话由服务端持久化，不经本地 store，见下节）；TS 中还不能与 `persistSession: false` 同用。
- Python 只支持内置 subprocess transport。
- 所有参与恢复的机器必须使用**相同的 `cwd`**（`projectKey` 由它推导）。
- store 只保存会话历史，**不保存**鉴权状态、应用配置、文件 checkpoint、数据保留策略。

### 文件 Checkpoint 与 rewind

```typescript
const q = query({
  prompt: '重构 auth 模块',
  options: { auth: accessTokenFromEnv(), enableFileCheckpointing: true },
});

// userMessageId 就是发消息时用的 SDKUserMessage.uuid
const preview = await q.rewindFiles(userMessageId, { dryRun: true });
if (preview.canRewind) {
  await q.rewindFiles(userMessageId);
}
```

```python
options = QoderAgentOptions(
    enable_file_checkpointing=True,
    extra_args={"replay-user-messages": None},  # 让响应流回放带 uuid 的 UserMessage
)
async with QoderSDKClient(options) as client:
    preview = await client.rewind_files(checkpoint_id, dry_run=True)
    if preview["canRewind"]:
        await client.rewind_files(checkpoint_id)
```

返回结构：

```typescript
type RewindFilesResult = {
  canRewind: boolean;
  error?: string;
  filesChanged?: string[];
  insertions?: number;
  deletions?: number;
};
```

失败语义有差别：**dry run** 返回 `{ canRewind: false, error }`；**执行模式**在 TS 里 Promise reject、在 Python 里抛异常。

Settings 交互：传 `settings` **对象**时 SDK 自动合并 `general.fileCheckpointing.enabled = true`；传 settings **文件路径字符串**时，需要自己在那个 JSON 里配好。

**回滚边界（容易误判）**：

- 只回滚本地文件 checkpoint —— MCP 调用、远程请求、数据库写入的副作用**不会**撤销。
- 通过 `Bash` 直接写文件的改动**不作为**可回滚快照。
- 目录级副作用不保证撤销。
- checkpoint ID 与会话绑定，跨会话无效。
- **rewind 不回滚对话历史**，只回滚文件。

### 云端 session 与本地 session 的生命周期差异

Cloud Agent runtime（[[sdk-cloud-agent]]）下，会话不再是"本地 transcript 文件"，而是 Cloud 侧的 [[session]] 实体（`sess_` 前缀）；创建时就**固定了 [[agent]] 的一个版本快照**，因此后续轮次不能再改 agent。

| 生命周期环节 | 本地 session | 云端 session |
| --- | --- | --- |
| 创建 | `sessionId` 自动生成或自传 | `session.create`（`environment_id` **必填**），ID 由 Cloud 分配并在 result 里回填 |
| 接续上一轮 | `resume` / `continue` | `session: { id }`，且**不能再传 `agent`** |
| 接续的前提 | 同一 `cwd` + 本地 transcript（或外置 store）可读 | 只需 `session_id`；**脚本可重启、可换机器** |
| 分叉 | `forkSession` + `resume`（可配 `upToMessageId`） | **无对等能力**，需新建 session |
| 改标题 / 标签 | `renameSession()` / `tagSession()` | 创建时传 `title`；后续修改需直接调 Cloud API |
| 历史存储位置 | CLI 用户数据目录（`QODER_CONFIG_DIR` 可改）或宿主 `SessionStore` | Cloud 服务端；`sessionStore` **不可用** |
| 会话内容读取 | `getSessionMessages()` 等一批管理函数 | 读 Cloud 事件流（`cloud_agent_event` / List Events），见 [[sse-event-stream]] |
| 当轮结束信号 | `result` 消息由 CLI 下发 | SDK 收到当前 turn 的 `session.status_idle` 后**合成** result，状态机见 [[session-lifecycle]] |
| 文件回滚 | `enableFileCheckpointing` + `rewindFiles()` | **不支持**（容器内文件不进本地 checkpoint） |
| 删除 / 归档 | `deleteSession()` | 走 Cloud API（`archived_at` 等），SDK 未包装 |
| 失败语义 | 镜像写入失败发 `mirror_error`，对话不中断 | SSE 断开且当轮未终止时，SDK 合成 error result（`is_error: true`） |

一句话结论：**外置 `SessionStore` 是"自己做跨机器会话"，Cloud session 是"让 Cloud 替你做"** —— 两者解决同一个需求且互斥；需要对历史数据有主权 / 自定义存储选前者，不想自建存储层选后者。

## 交叉引用

- [[sdk-overview]] — SDK 架构与启动握手，理解会话在哪一层
- [[sdk-cloud-agent]] — 云端 session 的完整选项、事件流与能力边界
- [[sdk-io-model]] — `SDKUserMessage.uuid` 从哪来（rewind 的锚点）
- [[sdk-errors]] — 会话恢复失败、进程退出与 `mirror_error` 的排查
- [[sdk-api-reference]] — `SessionStore`、`SDKSessionInfo`、`RewindFilesResult` 完整类型
- [[sdk-integration-scenarios]] — 后端任务服务为什么需要外置会话存储
- [[cli-session]] — CLI 本体的会话与历史概念
- [[cli-memory-system]] — 跨会话的长期记忆（与会话 transcript 不同层）
- [[session]] — Cloud 侧 Session 实体与字段
- [[agent]] — Cloud session 创建时固定的 agent 快照
- [[session-lifecycle]] — Cloud session 的状态迁移与 `status_idle` 语义
- [[sse-event-stream]] — 云端会话历史与实时事件的读取方式

## 来源

- raw/qodercli/sdk/session-control.md [official-docs] 2026-08-15
- raw/qodercli/sdk/session-storage.md [official-docs] 2026-08-15
- raw/qodercli/sdk/checkpoint.md [official-docs] 2026-08-15
- raw/qodercli/sdk/cloud-agent.md [official-docs] 2026-08-15
- raw/qodercli/sdk/references-typescript.md [official-docs] 2026-08-15
