# 列出 File

> 获取当前账户可见的 File 列表，支持分页和条件过滤。

## 路径

`GET /api/v1/forward/files`

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

## 查询参数

| 参数          | 类型      | 必选 | 说明                                                                                   |
| ----------- | ------- | -- | ------------------------------------------------------------------------------------ |
| `limit`     | integer | 否  | 分页大小，最大 100。                                                                         |
| `before_id` | string  | 否  | 向前翻页游标，与 `after_id` 互斥。                                                              |
| `after_id`  | string  | 否  | 向后翻页游标，与 `before_id` 互斥。                                                             |
| `name`      | string  | 否  | 按文件名搜索。                                                                              |
| `scope_id`  | string  | 否  | 按资源作用域 ID 过滤，常用于 Session 资源文件查询。传入时不要同时使用 `before_id` 或 `after_id`；当前游标参数在该过滤模式下不生效。 |

## 示例请求

```bash
curl -X GET "https://api.qoder.com/api/v1/forward/files" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

```json
{
  "data": [
    {
      "id": "file_xxx",
      "type": "file",
      "filename": "report.pdf",
      "size_bytes": 1024,
      "mime_type": "application/pdf",
      "created_at": "2026-07-23T10:00:00Z",
      "updated_at": "2026-07-23T10:00:00Z",
      "downloadable": true,
      "scope": null,
      "metadata": {
        "source": "console",
        "created_by": "forward"
      },
      "identity_id": null
    }
  ],
  "first_id": "file_xxx",
  "last_id": "file_xxx",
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
| `data`     | array       | File 对象数组。    |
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
