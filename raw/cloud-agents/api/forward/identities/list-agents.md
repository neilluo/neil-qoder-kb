# 列出 Identity 使用的 Template

> 查看某个 Identity 使用过的 Template 及其 Session 统计。

`GET /api/v1/forward/identities/{identity_id}/agents`

## 请求头

| Header        | 是否必填 | 说明             |
| ------------- | ---- | -------------- |
| Authorization | 是    | `Bearer <PAT>` |

## 路径参数

| 参数           | 类型     | 是否必填 | 说明                   |
| ------------ | ------ | ---- | -------------------- |
| identity\_id | string | 是    | Forward Identity ID。 |

## 示例响应

**HTTP 200 OK**

```json
{
  "data": [
    {
      "template_id": "tmpl_support",
      "template_name": "Support assistant",
      "session_count": 8,
      "last_active_at": "2026-07-14T10:30:00Z"
    }
  ]
}
```

## 响应字段

| 字段                       | 类型      | 说明                                      |                     |
| ------------------------ | ------- | --------------------------------------- | ------------------- |
| data                     | array   | Template 使用统计列表。                        |                     |
| data\[].template\_id     | string  | Forward Template ID。                    |                     |
| data\[].template\_name   | string  | Template 名称。                            |                     |
| data\[].session\_count   | integer | 该 Identity 使用该 Template 创建的 Session 数量。 |                     |
| data\[].last\_active\_at | string  | null                                    | 最近活跃时间，RFC 3339 格式。 |

## 错误

| HTTP | Type                   | Code                      | 触发条件                   |
| ---- | ---------------------- | ------------------------- | ---------------------- |
| 401  | `authentication_error` | `authentication_required` | PAT 无效、已过期或缺失。         |
| 404  | `not_found_error`      | -                         | Identity 不存在或当前调用方不可见。 |
