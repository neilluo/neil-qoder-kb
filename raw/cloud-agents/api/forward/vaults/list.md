# 列出 Vault

> 获取当前账户可见的 Vault 列表，支持分页和名称搜索。

## 路径

`GET /api/v1/forward/vaults`

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

## 查询参数

| 参数          | 类型      | 必选 | 说明                       |
| ----------- | ------- | -- | ------------------------ |
| `limit`     | integer | 否  | 分页大小，最大 100。             |
| `before_id` | string  | 否  | 向前翻页游标，与 `after_id` 互斥。  |
| `after_id`  | string  | 否  | 向后翻页游标，与 `before_id` 互斥。 |
| `name`      | string  | 否  | 按 `display_name` 搜索。     |

## 示例请求

```bash
curl -X GET "https://api.qoder.com/api/v1/forward/vaults" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

```json
{
  "data": [
    {
      "id": "vault_xxx",
      "type": "vault",
      "display_name": "mcp-vault",
      "metadata": {
        "created_by": "forward"
      },
      "created_at": "2026-07-23T10:00:00Z",
      "updated_at": "2026-07-23T10:00:00Z",
      "identity_id": null
    }
  ],
  "first_id": "vault_xxx",
  "last_id": "vault_xxx",
  "has_more": false
}
```

## 空列表响应

```json
{
  "data": [],
  "first_id": null,
  "last_id": null,
  "has_more": false
}
```

## 响应字段解释

| 字段         | 类型          | 说明            |
| ---------- | ----------- | ------------- |
| `data`     | array       | Vault 对象数组。   |
| `first_id` | string/null | 当前页第一条记录 ID。  |
| `last_id`  | string/null | 当前页最后一条记录 ID。 |
| `has_more` | boolean     | 是否还有更多记录。     |

## 错误码

| HTTP        | type                    | 触发条件             |
| ----------- | ----------------------- | ---------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或查询参数非法。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。      |
| 403         | `permission_error`      | 当前调用方无权访问该资源。    |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。 |
