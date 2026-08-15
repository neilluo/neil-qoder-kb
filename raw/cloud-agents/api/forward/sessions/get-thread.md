# 获取 Session Thread

> 获取指定 Forward Session 中的一个 Thread。

`GET /api/v1/forward/sessions/{session_id}/threads/{thread_id}`

## 请求参数

| 位置     | 参数            | 类型     | 是否必填 | 说明                                  |
| ------ | ------------- | ------ | ---- | ----------------------------------- |
| Header | Authorization | string | 是    | `Bearer <PAT>`                      |
| Path   | session\_id   | string | 是    | `sess_` 前缀的 Session ID。             |
| Path   | thread\_id    | string | 是    | `sthr_` 前缀且属于该 Session 的 Thread ID。 |

## 示例请求

```bash
curl -s -X GET 'https://api.qoder.com/api/v1/forward/sessions/sess_xxx/threads/sthr_child_xxx' \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

```json
{
  "id": "sthr_child_xxx",
  "type": "session_thread",
  "session_id": "sess_xxx",
  "parent_thread_id": "sthr_coordinator_xxx",
  "template_id": "tmpl_worker",
  "name": "research",
  "role": "child",
  "status": "idle",
  "stop_reason": { "type": "end_turn" },
  "created_by_tool_use_id": "toolu_xxx",
  "created_at": "2026-06-22T11:00:00Z",
  "updated_at": "2026-06-22T11:05:00Z"
}
```

返回值为 [Thread 对象](./data-structure#thread-对象)。

## 错误

| HTTP | Type                   | Code                      | 触发条件                     |
| ---- | ---------------------- | ------------------------- | ------------------------ |
| 401  | `authentication_error` | `authentication_required` | PAT 无效或已过期。              |
| 404  | `not_found`            | `session_not_found`       | Session 不存在或当前调用方不可见。    |
| 404  | `not_found_error`      | `thread_not_found`        | Thread 不存在或不属于该 Session。 |
| 502  | `api_error`            | `runtime_unavailable`     | Thread 运行服务暂时不可用。        |

## 备注

- 该接口可以读取已归档 Thread，是判断 Thread 最终状态的权威来源。
- Thread lifecycle Event 用于通知和恢复，不应作为归档结果的唯一判断依据。

<CardGroup cols={2}>
  <Card title="列出 Session Threads" icon="list" href="/zh/cloud-agents/api/forward/sessions/list-threads" />

  <Card title="归档 Session Thread" icon="archive" href="/zh/cloud-agents/api/forward/sessions/archive-thread" />
</CardGroup>
