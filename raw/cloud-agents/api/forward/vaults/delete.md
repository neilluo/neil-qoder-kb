# 删除 Vault

> 删除未被 Template 引用的 Vault。

## 路径

`DELETE /api/v1/forward/vaults/{id}`

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

删除前会执行 Template 引用检查。无引用时删除 Vault；删除后不再出现在默认列表中。

## 路径参数

| 参数   | 类型     | 必选 | 说明        |
| ---- | ------ | -- | --------- |
| `id` | string | 是  | Vault ID。 |

## 示例请求

```bash
curl -X DELETE "https://api.qoder.com/api/v1/forward/vaults/vault_xxx" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

```json
{
  "id": "vault_xxx",
  "type": "vault_deleted",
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

| HTTP        | type                    | 触发条件                       |
| ----------- | ----------------------- | -------------------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或分页参数非法。           |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。                |
| 403         | `permission_error`      | 当前调用方无权访问该 Vault。          |
| 404         | `not_found_error`       | Vault 不存在、未注册或不可见。         |
| 409         | `conflict_error`        | 幂等键冲突、创建恢复需要人工介入，或删除时仍被引用。 |
| 501         | `feature_not_available` | 当前尚未开放的 Vault 字段更新能力。      |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。           |
