# 获取 Identity 统计

> 获取当前账号的 Identity 汇总统计。

`GET /api/v1/forward/identities/stats`

## 请求头

| Header        | 是否必填 | 说明             |
| ------------- | ---- | -------------- |
| Authorization | 是    | `Bearer <PAT>` |

## 示例响应

**HTTP 200 OK**

```json
{
  "total_identities": 12,
  "active_identities": 8,
  "total_agents": 5,
  "total_sessions": 126
}
```

## 响应字段

| 字段                 | 类型      | 说明                    |
| ------------------ | ------- | --------------------- |
| total\_identities  | integer | 当前账号的 Identity 总数。    |
| active\_identities | integer | 最近活跃的 Identity 数量。    |
| total\_agents      | integer | 当前账号使用过的 Template 总数。 |
| total\_sessions    | integer | 当前账号的 Session 总数。     |

## 错误

| HTTP | Type                   | Code                      | 触发条件           |
| ---- | ---------------------- | ------------------------- | -------------- |
| 401  | `authentication_error` | `authentication_required` | PAT 无效、已过期或缺失。 |
| 500  | `api_error`            | -                         | 统计查询失败。        |

## 备注

`active_identities` 按最近 7 天内有活动的 Identity 统计。
