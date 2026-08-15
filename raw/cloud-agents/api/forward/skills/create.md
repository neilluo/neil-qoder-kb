# 创建 Skill

> 上传 Skill 压缩包并创建 Skill。

## 路径

`POST /api/v1/forward/skills`

## 请求头

| 头部                | 必选 | 说明                                                                                                             |
| ----------------- | -- | -------------------------------------------------------------------------------------------------------------- |
| `Authorization`   | 是  | `Bearer <PAT>`                                                                                                 |
| `Idempotency-Key` | 否  | 可选创建请求幂等键。传入时相同 key 只能用于相同请求；不传时不提供本地幂等重放保护。                                                                   |
| `Content-Type`    | 是  | `multipart/form-data`，且必须包含 `boundary`；使用 curl `-F`、浏览器 `FormData` 或 SDK multipart 功能时由客户端自动生成，请勿手工设置该 Header。 |

## Form 字段

| 字段            | 类型          | 必选 | 说明                                                                                       |
| ------------- | ----------- | -- | ---------------------------------------------------------------------------------------- |
| `file`        | file        | 是  | Skill zip 包；解码后的文件内容最大 50 MiB。Forward 为 multipart framing 预留额外空间，但文件本身超过 50 MiB 时返回 400。 |
| `name`        | string      | 否  | 兼容字段，创建上传时不生效；最终名称从上传包内 Markdown（如 `SKILL.md`）解析。                                        |
| `description` | string      | 否  | 兼容字段，创建上传时不生效；最终描述从上传包内 Markdown（如 `SKILL.md`）解析。                                        |
| `metadata`    | JSON string | 否  | 调用方元数据对象，最多 15 个键。                                                                       |
| `icon_id`     | string      | 否  | Forward Resource icon 公开 ID。                                                             |

## 示例请求

```bash
curl -X POST "https://api.qoder.com/api/v1/forward/skills" \
  -H "Authorization: Bearer $QODER_PAT" \
  -H "Idempotency-Key: create-skill-001" \
  -F "file=@skill.zip;type=application/zip" \
  -F 'metadata={"source":"console"}'
```

## 示例响应

HTTP `201 Created`

```json
{
  "id": "skill_xxx",
  "type": "skill",
  "display_title": "customer-reply",
  "description": "Customer reply skill",
  "source": "custom",
  "metadata": {
    "source": "console",
    "created_by": "forward"
  },
  "created_at": "2026-07-23T10:00:00Z",
  "updated_at": "2026-07-23T10:00:00Z",
  "identity_id": null,
  "icon_url": null,
  "binding_info": {
    "agent_template_count": 0
  }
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

| HTTP        | type                    | 触发条件             |
| ----------- | ----------------------- | ---------------- |
| 400         | `invalid_request_error` | 请求体、路径参数或查询参数非法。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。      |
| 403         | `permission_error`      | 当前调用方无权访问该资源。    |
| 409         | `conflict_error`        | 资源状态、引用关系或幂等键冲突。 |
| 429         | `rate_limit_error`      | 上传容量不足。          |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。 |
