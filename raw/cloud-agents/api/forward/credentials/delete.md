# 删除 Credential

> 删除指定 Vault 下的 Credential。

## 路径

`DELETE /api/v1/forward/vaults/{id}/credentials/{cred_id}`

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

Forward 先确认调用方拥有对应 Vault，再删除 Credential。

## 路径参数

| 参数        | 类型     | 必选 | 说明             |
| --------- | ------ | -- | -------------- |
| `id`      | string | 是  | Vault ID。      |
| `cred_id` | string | 是  | Credential ID。 |

## 示例请求

```bash
curl -X DELETE "https://api.qoder.com/api/v1/forward/vaults/vault_xxx/credentials/vcred_xxx" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

```json
{
  "id": "vcred_xxx",
  "type": "vault_credential_deleted",
  "deleted": true
}
```

## 响应字段解释

| 字段        | 类型      | 说明         |
| --------- | ------- | ---------- |
| `id`      | string  | 被删除资源的 ID。 |
| `type`    | string  | 删除结果类型。    |
| `deleted` | boolean | 是否已删除。     |

## 错误码

| HTTP        | type                    | 触发条件                                                             |
| ----------- | ----------------------- | ---------------------------------------------------------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或分页参数非法，包括 `auth` 字段不符合要求（如 `static_bearer` 缺少 `token`）。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。                                                      |
| 403         | `permission_error`      | 当前调用方无权访问所属 Vault 或 Credential。                                  |
| 404         | `not_found_error`       | Vault/Credential 不存在或不可见。                                        |
| 409         | `conflict_error`        | Credential 状态冲突。                                                 |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。                                                 |

> Credential 请求中的认证信息属于敏感数据。部分详细校验消息会被替换为统一的脱敏文案，HTTP 状态码和错误 `type` 保持不变。
