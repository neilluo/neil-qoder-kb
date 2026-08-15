# 更新 Skill

> 修改 Skill 的基础信息、内容、metadata 或图标。

## 路径

`PUT /api/v1/forward/skills/{id}`

## 请求头

| 头部              | 必选 | 说明                 |
| --------------- | -- | ------------------ |
| `Authorization` | 是  | `Bearer <PAT>`     |
| `Content-Type`  | 是  | `application/json` |

## 路径参数

| 参数   | 类型     | 必选 | 说明        |
| ---- | ------ | -- | --------- |
| `id` | string | 是  | Skill ID。 |

## 请求体

| 字段                 | 类型          | 必选 | 说明                                                                                                |
| ------------------ | ----------- | -- | ------------------------------------------------------------------------------------------------- |
| `name`             | string      | 否  | 新名称。                                                                                              |
| `description`      | string      | 否  | 新描述。                                                                                              |
| `content`          | string      | 否  | 新内容。解码后内容最大 50 MiB，超过返回 400。                                                                      |
| `content_encoding` | string      | 否  | `content` 的编码。支持 `base64`、`utf-8`、`utf8`、`plain`、`text`；省略时按 UTF-8 文本处理。传入该字段时必须同时提供非空 `content`。 |
| `metadata`         | object      | 否  | 元数据对象，会替换当前 metadata；传入时不能为 `null`，metadata value 必须为 string。                                     |
| `icon_id`          | string/null | 否  | 更新或清空 Forward icon。                                                                               |

## 示例请求

```json
{
  "description": "Updated customer reply skill",
  "content": "UEsDB...",
  "content_encoding": "base64",
  "metadata": {
    "source": "console",
    "updated": "true"
  }
}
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

| 字段                                  | 类型          | 说明                       |
| ----------------------------------- | ----------- | ------------------------ |
| `id`                                | string      | Skill ID。                |
| `type`                              | string      | 固定为 `skill`。             |
| `display_title`                     | string      | Skill 展示名称。              |
| `description`                       | string      | Skill 描述。                |
| `source`                            | string      | Skill 来源。                |
| `metadata`                          | object      | Skill 元数据。               |
| `created_at`                        | string      | 创建时间，RFC 3339 格式。        |
| `updated_at`                        | string      | 最后更新时间，RFC 3339 格式。      |
| `identity_id`                       | string/null | Forward 归属身份。            |
| `icon_url`                          | string/null | 图标 URL。                  |
| `binding_info.agent_template_count` | integer     | 绑定该 Skill 的 Template 数量。 |

## 错误码

| HTTP        | type                    | 触发条件                                |
| ----------- | ----------------------- | ----------------------------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或查询参数非法；包括内容（解码后）超过 50 MiB。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。                         |
| 403         | `permission_error`      | 当前调用方无权访问该资源。                       |
| 404         | `not_found_error`       | 资源不存在或不可见。                          |
| 413         | `invalid_request_error` | 请求体超过大小上限。                          |
| 429         | `rate_limit_error`      | 上传容量不足。                             |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。                    |
