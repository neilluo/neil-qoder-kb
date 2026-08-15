# 获取 Schedule

> 根据 ID 获取 Forward Schedule。

`GET /api/v1/forward/schedules/{schedule_id}`

返回完整 Schedule 对象；归档 Schedule 仍可通过 ID 查询。

## 请求头

| Header        | 是否必填 | 说明             |
| ------------- | ---- | -------------- |
| Authorization | 是    | `Bearer <PAT>` |

## 路径参数

| 参数           | 类型     | 是否必填 | 说明                   |
| ------------ | ------ | ---- | -------------------- |
| schedule\_id | string | 是    | Forward Schedule ID。 |

## 示例请求

```bash theme={null}
curl -s -X GET 'https://api.qoder.com/api/v1/forward/schedules/sched_019f00112233445566778899aabbccdd' \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

```json theme={null}
{
  "id": "sched_019f00112233445566778899aabbccdd",
  "identity_id": "idn_019eabc123",
  "template_id": "tmpl_support",
  "name": "Daily tech brief",
  "description": "Generate a daily technology news summary",
  "status": "active",
  "initial_events": [
    {
      "type": "user.message",
      "content": "Summarize current technology news in five bullet points."
    }
  ],
  "execution": {
    "session_mode": "new_session",
    "max_concurrent_runs": 1,
    "max_attempts": 2,
    "timeout_ms": 300000
  },
  "trigger_policy": {
    "type": "cron",
    "expression": "0 9 * * *",
    "timezone": "Asia/Shanghai",
    "upcoming_runs_at": [
      "2026-06-23T01:00:00Z"
    ]
  },
  "environment_id": "env_019e64e01a137caf953ac2ac7b42ec5c",
  "sinks": [
    {
      "type": "im_channel",
      "channel_pairing_id": "pair_019eabc123"
    }
  ],
  "metadata": {},
  "created_at": "2026-06-22T10:00:00Z",
  "updated_at": "2026-06-22T10:00:00Z"
}
```

## 响应字段

| 字段  | 类型     | 说明              |
| --- | ------ | --------------- |
| 返回值 | object | 完整 Schedule 对象。 |

响应中的 `execution.max_attempts` 为公开执行策略，默认 `1`，允许值为 `1` 或 `2`。`2` 表示同一个 Schedule Run 在首次执行失败后，最多由服务端自动再尝试一次。是否实际重试以 Schedule Run 的 `attempt` 字段为准。

响应中的 Pairing Sink 只包含 `type=im_channel` 和 `channel_pairing_id`。实际 Channel、外部用户或 Conversation 路由由服务端解析，不对外返回；没有显式 Sink 时返回 `sinks: []`。

## 错误

| HTTP | Type                   | Code                      | 触发条件                   |
| ---- | ---------------------- | ------------------------- | ---------------------- |
| 404  | `not_found_error`      | `schedule_not_found`      | Schedule 不存在或当前调用方不可见。 |
| 401  | `authentication_error` | `authentication_required` | PAT 无效或已过期。            |

## 备注

- `status` 只表达 `active` 或 `paused`；归档状态通过 `archived_at` 表达。
- Schedule 对象不暴露 Vault、Memory Store、原始环境变量等运行时私有字段。

## 相关

<CardGroup cols={2}>
  <Card title="更新 Schedule" icon="pencil" href="/cloud-agents/api/forward/schedules/update" />

  <Card title="列出 Schedule Runs" icon="history" href="/cloud-agents/api/forward/schedule-runs/list" />
</CardGroup>
