# 更新 Channel

> 更新 Channel 绑定、展示名、启停状态或回复选项。

`POST /api/v1/forward/channels/{channel_id}`

使用 merge-patch 语义，未出现字段保持不变。

## 请求头

| Header          | 是否必填 | 说明                 |
| --------------- | ---- | ------------------ |
| Authorization   | 是    | `Bearer <PAT>`     |
| Content-Type    | 是    | `application/json` |
| Idempotency-Key | 否    | 有副作用请求可选的幂等键。      |

## 路径参数

| 参数          | 类型     | 是否必填 | 说明          |
| ----------- | ------ | ---- | ----------- |
| channel\_id | string | 是    | Channel ID。 |

## 请求体参数

| 参数                                | 类型      | 是否必填 | 说明                                 |
| --------------------------------- | ------- | ---- | ---------------------------------- |
| name                              | string  | 否    | Channel 展示名。                       |
| identity\_id                      | string  | 否    | `fixed` 模式下新的 Forward Identity ID。 |
| template\_id                      | string  | 否    | `fixed` 模式下新的 Forward Template ID。 |
| enabled                           | boolean | 否    | 人工启停开关。                            |
| channel\_config.credentials       | object  | 否    | 更新渠道凭据，用于凭据轮换。                     |
| channel\_config.response\_options | object  | 否    | 回复内容可见性配置。                         |

## 示例请求

```bash
curl -s -X POST 'https://api.qoder.com/api/v1/forward/channels/channel_019eabc123' \
  -H "Authorization: Bearer $QODER_PAT" \
  -H "Content-Type: application/json" \
  -d '{
  "enabled": false,
  "channel_config": {
    "response_options": {
      "include_tool_calls": true,
      "include_thinking": false
    }
  }
}'
```

## 示例响应

**HTTP 200 OK**

```json
{
  "id": "channel_019eabc123",
  "type": "channel",
  "identity_id": "idn_019eabc123",
  "identity_resolution": {
    "mode": "fixed"
  },
  "template_id": "tmpl_support",
  "channel_type": "feishu",
  "name": "Support Feishu channel",
  "enabled": false,
  "binding_status": "bound",
  "channel_config": {
    "response_options": {
      "include_tool_calls": true,
      "include_thinking": false
    }
  },
  "created_at": "2026-06-18T10:00:00Z",
  "updated_at": "2026-06-18T10:30:00Z"
}
```

## 响应字段

| 字段  | 类型     | 说明               |
| --- | ------ | ---------------- |
| 返回值 | object | 更新后的 Channel 对象。 |

## 错误码

| HTTP | Type                    | 触发条件             |
| ---- | ----------------------- | ---------------- |
| 400  | `invalid_request_error` | 请求体不合法。          |
| 401  | `authentication_error`  | PAT 无效或已过期。      |
| 404  | `not_found_error`       | Channel 不存在。     |
| 404  | `not_found_error`       | 新的 Template 不存在。 |
| 404  | `not_found_error`       | 新的 Identity 不存在。 |
| 409  | `conflict_error`        | 新的 Identity 已停用。 |

## 注意事项

- `identity_resolution.mode` 创建后不可更新；需要切换模式时必须删除并重建 Channel。
- `pairing` 模式不允许更新 `identity_id` 或 `template_id`，二者由 Pairing API 按消息范围绑定。
- `id`、`type` 和 `channel_type` 不允许更新。
- `binding_status` 由系统维护。
- `enabled=true` 只打开人工开关，不改变 `binding_status`。
- `fixed` 模式更新 `identity_id` 或 `template_id` 后，已有会话关系可能停止复用，新消息按新绑定创建会话。

## 相关

<CardGroup cols={2}>
  <Card title="获取 Channel" icon="file-text" href="/cloud-agents/api/forward/channels/get" />

  <Card title="列出 Channels" icon="list" href="/cloud-agents/api/forward/channels/list" />
</CardGroup>
