# 修改 Environment

> 通过 POST 修改 Environment 的配置和展示信息。

## 路径

`POST /api/v1/forward/environments/{id}`

## 请求头

| 头部              | 必选 | 说明                 |
| --------------- | -- | ------------------ |
| `Authorization` | 是  | `Bearer <PAT>`     |
| `Content-Type`  | 是  | `application/json` |

## 路径参数

| 参数   | 类型     | 必选 | 说明              |
| ---- | ------ | -- | --------------- |
| `id` | string | 是  | Environment ID。 |

## 请求体

| 字段            | 类型     | 必选 | 说明                                      |
| ------------- | ------ | -- | --------------------------------------- |
| `name`        | string | 否  | 新名称。                                    |
| `description` | string | 否  | 新描述。                                    |
| `config`      | object | 否  | 新配置；传入时不能为 `null`，显式 `null` 返回 400。     |
| `metadata`    | object | 否  | 要合并的元数据；传入时不能为 `null`，显式 `null` 返回 400。 |

## 示例请求

```bash
curl -X POST "https://api.qoder.com/api/v1/forward/environments/env_xxx" \
  -H "Authorization: Bearer $QODER_PAT" \
  -H "Content-Type: application/json" \
  -d '{"name":"dev-env-updated"}'
```

## 示例响应

**HTTP 200 OK**

```json
{
  "id": "env_xxx",
  "type": "environment",
  "name": "dev-env",
  "description": "Development environment",
  "config": {"type": "cloud"},
  "metadata": {"created_by": "forward"},
  "created_at": "2026-07-23T10:00:00Z",
  "updated_at": "2026-07-23T10:00:00Z",
  "identity_id": null
}
```

## 响应字段解释

| 字段            | 类型          | 说明                  |
| ------------- | ----------- | ------------------- |
| `id`          | string      | Environment ID。     |
| `type`        | string      | 固定为 `environment`。  |
| `name`        | string      | Environment 名称。     |
| `description` | string      | Environment 描述。     |
| `config`      | object      | Environment 配置。     |
| `metadata`    | object      | Environment 元数据。    |
| `created_at`  | string      | 创建时间，RFC 3339 格式。   |
| `updated_at`  | string      | 最后更新时间，RFC 3339 格式。 |
| `identity_id` | string/null | Forward 归属身份。       |

## 错误码

| HTTP        | type                    | 触发条件             |
| ----------- | ----------------------- | ---------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或查询参数非法。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。      |
| 403         | `permission_error`      | 当前调用方无权访问该资源。    |
| 404         | `not_found_error`       | 资源不存在或不可见。       |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。 |
