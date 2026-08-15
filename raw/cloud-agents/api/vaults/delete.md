# 删除 Vault

> 删除一个 Vault。

`DELETE /api/v1/cloud/vaults/{vault_id}`

删除 Vault 并返回删除确认。

## 路径参数

| 参数         | 类型     | 说明                       |
| ---------- | ------ | ------------------------ |
| `vault_id` | string | 以 `vault_` 为前缀的 Vault ID |

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

## 示例请求

```bash
curl -X DELETE https://api.qoder.com/api/v1/cloud/vaults/vault_019e3bb940277f0db05ab74291acf6ef \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

```json
{
  "id": "vault_019e3bb940277f0db05ab74291acf6ef",
  "type": "vault_deleted"
}
```

删除成功通过响应体中的 `"type": "vault_deleted"` 标识。

## 错误码

| HTTP | type                   | 触发条件           |
| ---- | ---------------------- | -------------- |
| 401  | `authentication_error` | 缺少或无效的认证令牌     |
| 404  | `not_found_error`      | Vault 不存在或无权访问 |

完整错误信封说明详见 [错误参考](/zh/cloud-agents/api/conventions/errors)。

## 相关

<CardGroup cols={2}>
  <Card title="Vaults" icon="key" href="/zh/cloud-agents/vaults">
    安全地存储凭据并注入到 Agent Session。
  </Card>
</CardGroup>
