# 列出 Environment

> 获取当前账户可见的 Environment 列表，支持游标分页。

## 路径

`GET /api/v1/forward/environments`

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

## 示例请求

```bash
curl -X GET "https://api.qoder.com/api/v1/forward/environments" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

```json
{
  "data": [
    {
      "id": "env_xxx",
      "type": "environment",
      "name": "dev-env",
      "description": "Development environment",
      "config": {
        "type": "cloud"
      },
      "metadata": {
        "source": "console"
      },
      "created_at": "2026-07-23T10:00:00Z",
      "updated_at": "2026-07-23T10:00:00Z",
      "identity_id": null
    }
  ],
  "first_id": "env_xxx",
  "last_id": "env_xxx",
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

| 字段                   | 类型          | 说明                                      |
| -------------------- | ----------- | --------------------------------------- |
| `data`               | array       | Environment 对象数组。                       |
| `data[].id`          | string      | Environment ID，前缀为 `env_`。              |
| `data[].type`        | string      | 固定为 `environment`。                      |
| `data[].name`        | string      | Environment 名称。                         |
| `data[].description` | string      | Environment 描述。                         |
| `data[].config`      | object      | Environment 配置对象，例如 `{"type":"cloud"}`。 |
| `data[].metadata`    | object      | Environment 元数据，默认为 `{}`。               |
| `data[].created_at`  | string      | UTC 创建时间，RFC 3339 格式。                   |
| `data[].updated_at`  | string      | UTC 最后更新时间，RFC 3339 格式。                 |
| `data[].identity_id` | string/null | Forward 归属身份。                           |
| `first_id`           | string/null | 当前页第一条记录 ID。                            |
| `last_id`            | string/null | 当前页最后一条记录 ID。                           |
| `has_more`           | boolean     | 是否还有更多记录。                               |

## 错误码

| HTTP        | type                    | 触发条件             |
| ----------- | ----------------------- | ---------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或查询参数非法。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。      |
| 403         | `permission_error`      | 当前调用方无权访问该资源。    |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。 |
