# 归档 Session

> 归档一个 Session。

`POST /api/v1/cloud/sessions/{session_id}/archive`

归档 Session，并返回更新后的 [Session 对象](/zh/cloud-agents/api/sessions/schemas#session-对象)。归档会设置 `archived_at`；`status` 字段本身不会变为 `"archived"`。

## 路径参数

| 参数           | 类型     | 说明                        |
| ------------ | ------ | ------------------------- |
| `session_id` | string | 以 `sess_` 为前缀的 Session ID |

## 请求头

| 头部              | 必选 | 说明                  |
| --------------- | -- | ------------------- |
| `Authorization` | 是  | `Bearer $QODER_PAT` |

## 示例请求

```bash
curl -X POST https://api.qoder.com/api/v1/cloud/sessions/sess_019e3bb1e8c171fd9abbb1477ffb84cc/archive \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

返回 [Session 对象](/zh/cloud-agents/api/sessions/schemas#session-对象)，其中 `archived_at` 已填充。

```json
{
  "id": "sess_019ef30a4f0275678965d496ab542ef0",
  "type": "session",
  "agent": {
    "id": "agent_019eda46c02b754499cdd3e282dbb8f1",
    "type": "agent",
    "version": 1,
    "name": "dev-agent",
    "description": "",
    "model": {"id": "ultimate", "effective_context_window": 200000},
    "system": "You are an expert software engineer.",
    "tools": [{"enabled_tools": ["Bash", "Read", "Write", "Edit", "Glob", "Grep"], "type": "agent_toolset_20260401"}],
    "skills": [],
    "mcp_servers": []
  },
  "archived_at": "2026-06-23T05:53:07.524734Z",
  "created_at": "2026-06-22T02:38:23.006797Z",
  "deployment_id": null,
  "environment_id": "env_019eed3178647ceb92c821573e9f9bad",
  "metadata": {},
  "outcome_evaluations": [],
  "resources": [],
  "stats": {"active_seconds": 0, "duration_seconds": 0},
  "status": "idle",
  "title": "test-patch-title",
  "updated_at": "2026-06-23T05:53:07.524734Z",
  "usage": {"total_credits": 2.5},
  "environment_variables": {},
  "vault_ids": []
}
```

## 错误码

| HTTP | 类型                     | 触发条件        |
| ---- | ---------------------- | ----------- |
| 401  | `authentication_error` | PAT 无效或过期   |
| 404  | `not_found_error`      | Session 不存在 |

**HTTP 404 Not Found**

```json
{
  "type": "error",
  "request_id": "cb80235f-76a2-4ff3-9e28-5aa2da12dc14",
  "error": {
    "type": "not_found_error",
    "message": "Session 'sess_does_not_exist_0000000000000000000000000000' was not found."
  }
}
```

完整错误信封格式见 [错误参考](/zh/cloud-agents/api/conventions/errors)。

## 相关

<CardGroup cols={2}>
  <Card title="启动 Session" icon="play" href="/zh/cloud-agents/sessions">
    让 Agent 在环境中以有状态对话的方式运行。
  </Card>
</CardGroup>
