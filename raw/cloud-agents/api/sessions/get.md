# 获取 Session

> 按 ID 获取 Session。

`GET /api/v1/cloud/sessions/{session_id}`

返回一个 [Session 对象](/zh/cloud-agents/api/sessions/schemas#session-对象)。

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
curl -X GET https://api.qoder.com/api/v1/cloud/sessions/sess_019e3bb1e8c171fd9abbb1477ffb84cc \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

返回 [Session 对象](/zh/cloud-agents/api/sessions/schemas#session-对象)。嵌套 `agent` 遵循 [Session 嵌入 agent](/zh/cloud-agents/api/sessions/schemas#session-嵌入-agent) 的字段规则。

```json
{
  "id": "sess_019ef30a4f0275678965d496ab542ef0",
  "type": "session",
  "agent": {
    "description": "",
    "id": "agent_019eda46c02b754499cdd3e282dbb8f1",
    "mcp_servers": [],
    "model": {
      "id": "ultimate",
      "effective_context_window": 200000
    },
    "name": "dev-agent",
    "skills": [],
    "system": "You are an expert software engineer.",
    "tools": [{"enabled_tools": ["Bash", "Read", "Write", "Edit", "Glob", "Grep"], "type": "agent_toolset_20260401"}],
    "type": "agent",
    "version": 1
  },
  "archived_at": null,
  "created_at": "2026-06-23T05:53:19.77484Z",
  "deployment_id": null,
  "environment_id": "env_019eed3178647ceb92c821573e9f9bad",
  "environment_variables": {},
  "metadata": {"purpose": "doc-verification"},
  "outcome_evaluations": [],
  "resources": [],
  "stats": {"active_seconds": 0, "duration_seconds": 0},
  "status": "idle",
  "title": "doc-review-test",
  "updated_at": "2026-06-23T05:53:19.77484Z",
  "usage": {"total_credits": 1.25},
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
