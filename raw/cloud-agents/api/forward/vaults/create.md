# 创建 Vault

> 创建 Vault，并设置 metadata。

## 路径

`POST /api/v1/forward/vaults`

## 请求头

| 头部                | 必选 | 说明                                           |
| ----------------- | -- | -------------------------------------------- |
| `Authorization`   | 是  | `Bearer <PAT>`                               |
| `Idempotency-Key` | 否  | 可选创建请求幂等键。传入时相同 key 只能用于相同请求；不传时不提供本地幂等重放保护。 |
| `Content-Type`    | 是  | `application/json`                           |

## 请求体

| 字段             | 类型     | 必选 | 说明         |
| -------------- | ------ | -- | ---------- |
| `display_name` | string | 是  | Vault 展示名。 |
| `metadata`     | object | 否  | 元数据对象。     |

## 示例请求

```bash
curl -X POST "https://api.qoder.com/api/v1/forward/vaults" \
  -H "Authorization: Bearer $QODER_PAT" \
  -H "Content-Type: application/json" \
  -d '{
    "display_name": "mcp-vault",
    "metadata": {"source": "console"}
  }'
```

## 示例响应

HTTP `201 Created`

```json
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
```

## 响应字段解释

| 字段             | 类型          | 说明                  |
| -------------- | ----------- | ------------------- |
| `id`           | string      | Vault ID。           |
| `type`         | string      | 固定为 `vault`。        |
| `display_name` | string      | Vault 展示名。          |
| `metadata`     | object      | Vault 元数据。          |
| `created_at`   | string      | 创建时间，RFC 3339 格式。   |
| `updated_at`   | string      | 最后更新时间，RFC 3339 格式。 |
| `identity_id`  | string/null | Forward 归属身份。       |

## 错误码

| HTTP        | type                    | 触发条件             |
| ----------- | ----------------------- | ---------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或查询参数非法。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。      |
| 403         | `permission_error`      | 当前调用方无权访问该资源。    |
| 409         | `conflict_error`        | 资源状态、引用关系或幂等键冲突。 |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。 |
