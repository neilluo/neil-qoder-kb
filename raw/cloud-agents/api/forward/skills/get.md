# 查询 Skill

> 根据 Skill ID 获取单个 Skill；可按需返回内容。

## 路径

`GET /api/v1/forward/skills/{id}`

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

## 路径参数

| 参数   | 类型     | 必选 | 说明        |
| ---- | ------ | -- | --------- |
| `id` | string | 是  | Skill ID。 |

## 查询参数

| 参数                | 类型      | 必选 | 说明                                           |
| ----------------- | ------- | -- | -------------------------------------------- |
| `include_content` | boolean | 否  | 为 `true` 时返回 `content` 与 `content_encoding`。 |

## 示例请求

```bash
curl -X GET "https://api.qoder.com/api/v1/forward/skills/skill_xxx" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

```json
{
  "id": "skill_xxx",
  "type": "skill",
  "display_title": "customer-reply",
  "description": "Customer reply skill",
  "source": "custom",
  "metadata": {"created_by": "forward"},
  "created_at": "2026-07-23T10:00:00Z",
  "updated_at": "2026-07-23T10:00:00Z",
  "identity_id": null,
  "icon_url": null,
  "binding_info": {"agent_template_count": 0}
}
```

## 响应字段解释

| 字段                                  | 类型          | 说明                                      |
| ----------------------------------- | ----------- | --------------------------------------- |
| `id`                                | string      | Skill ID。                               |
| `type`                              | string      | 固定为 `skill`。                            |
| `display_title`                     | string      | 展示名称。                                   |
| `description`                       | string      | 描述。                                     |
| `source`                            | string      | Skill 来源。                               |
| `metadata`                          | object      | 元数据。                                    |
| `created_at`                        | string      | 创建时间，RFC 3339 格式。                       |
| `updated_at`                        | string      | 最后更新时间，RFC 3339 格式。                     |
| `identity_id`                       | string/null | Forward 归属身份，PAT 创建时通常为 `null`。         |
| `icon_url`                          | string/null | Forward icon URL。                       |
| `binding_info.agent_template_count` | integer     | 绑定该 Skill 的 Template 数量。                |
| `content`                           | string      | `include_content=true` 时返回。             |
| `content_encoding`                  | string      | `include_content=true` 时返回，例如 `base64`。 |

## 错误码

| HTTP        | type                    | 触发条件             |
| ----------- | ----------------------- | ---------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或查询参数非法。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。      |
| 403         | `permission_error`      | 当前调用方无权访问该资源。    |
| 404         | `not_found_error`       | 资源不存在或不可见。       |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。 |
