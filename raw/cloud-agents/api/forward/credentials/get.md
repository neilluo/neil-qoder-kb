# 查询 Credential

> 获取指定 Vault 下的单个 Credential；认证信息以脱敏形式返回。

## 路径

`GET /api/v1/forward/vaults/{id}/credentials/{cred_id}`

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

## 路径参数

| 参数        | 类型     | 必选 | 说明             |
| --------- | ------ | -- | -------------- |
| `id`      | string | 是  | Vault ID。      |
| `cred_id` | string | 是  | Credential ID。 |

## 示例请求

```bash
curl -X GET "https://api.qoder.com/api/v1/forward/vaults/vault_xxx/credentials/vcred_xxx" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

```json
{
  "id": "vcred_xxx",
  "type": "vault_credential",
  "vault_id": "vault_xxx",
  "auth": {"type": "static_bearer", "mcp_server_url": "https://mcp.example.com"},
  "display_name": "",
  "metadata": {"created_by": "forward"},
  "created_at": "2026-07-23T10:00:00Z",
  "updated_at": "2026-07-23T10:00:00Z"
}
```

## 响应字段解释

| 字段             | 类型     | 说明                      |
| -------------- | ------ | ----------------------- |
| `id`           | string | Credential ID。          |
| `type`         | string | 固定为 `vault_credential`。 |
| `vault_id`     | string | 所属 Vault ID。            |
| `auth`         | object | 脱敏后的认证信息。               |
| `display_name` | string | 当前固定为空字符串。              |
| `metadata`     | object | 元数据。                    |
| `created_at`   | string | 创建时间，RFC 3339 格式。       |
| `updated_at`   | string | 最后更新时间，RFC 3339 格式。     |

## 错误码

| HTTP        | type                    | 触发条件             |
| ----------- | ----------------------- | ---------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或查询参数非法。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。      |
| 403         | `permission_error`      | 当前调用方无权访问该资源。    |
| 404         | `not_found_error`       | 资源不存在或不可见。       |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。 |
