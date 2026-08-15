# 查询 File

> 根据 File ID 获取单个 File 的元数据。

## 路径

`GET /api/v1/forward/files/{file_id}`

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

## 路径参数

| 参数        | 类型     | 必选 | 说明            |
| --------- | ------ | -- | ------------- |
| `file_id` | string | 是  | 要查询的 File ID。 |

## 示例请求

```bash
curl -X GET "https://api.qoder.com/api/v1/forward/files/file_xxx" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

```json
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
  "metadata": {"created_by": "forward"},
  "identity_id": null
}
```

## 响应字段解释

| 字段             | 类型          | 说明                  |
| -------------- | ----------- | ------------------- |
| `id`           | string      | File ID。            |
| `type`         | string      | 固定为 `file`。         |
| `filename`     | string      | 文件名。                |
| `size_bytes`   | integer     | 文件大小。               |
| `mime_type`    | string      | MIME 类型。            |
| `created_at`   | string      | 创建时间，RFC 3339 格式。   |
| `updated_at`   | string      | 最后更新时间，RFC 3339 格式。 |
| `downloadable` | boolean     | 是否可下载。              |
| `scope`        | object/null | 文件关联的资源作用域信息。       |
| `metadata`     | object      | 元数据。                |
| `identity_id`  | string/null | Forward 归属身份。       |

## 错误码

| HTTP        | type                    | 触发条件             |
| ----------- | ----------------------- | ---------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或查询参数非法。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。      |
| 403         | `permission_error`      | 当前调用方无权访问该资源。    |
| 404         | `not_found_error`       | 资源不存在或不可见。       |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。 |
