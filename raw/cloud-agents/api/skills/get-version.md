# 获取 Skill 版本

> 根据版本号获取单个 Skill 版本的详细信息。

`GET /api/v1/cloud/skills/{skill_id}/versions/{version}`

根据版本号获取单个 Skill 版本的详细信息。

## 请求头

| 头部              | 必选 | 说明                   |
| --------------- | -- | -------------------- |
| `Authorization` | 是  | `Bearer <PAT 或 SAT>` |

## 路径参数

| 参数         | 类型     | 必选 | 说明           |
| ---------- | ------ | -- | ------------ |
| `skill_id` | string | 是  | Skill 的唯一标识符 |
| `version`  | string | 是  | 版本号，仅接受数字时间戳 |

## 示例请求

```bash
curl -X GET "https://api.qoder.com/api/v1/cloud/skills/skill_019e3bba474b73cfaf19eae9b5f5e66d/versions/1759178010641129" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

```json
{
  "id": "skillver_019e3bba474b7f10a3c2b4d5e6f70123",
  "type": "skill_version",
  "skill_id": "skill_019e3bba474b73cfaf19eae9b5f5e66d",
  "version": "1759178010641129",
  "name": "my-custom-skill",
  "description": "自定义 Skill 示例",
  "directory": "my-custom-skill",
  "created_at": "2026-05-18T15:35:24.248164Z"
}
```

## 响应字段

响应为 [Skill version 对象](/zh/cloud-agents/api/skills/schemas#skill-version-对象)。

| 字段            | 类型     | 说明                                         |
| ------------- | ------ | ------------------------------------------ |
| `id`          | string | 版本唯一标识符                                    |
| `type`        | string | 资源类型，固定为 `"skill_version"`                 |
| `skill_id`    | string | 所属 Skill 的 ID                              |
| `version`     | string | 版本号                                        |
| `name`        | string | 该版本 `SKILL.md` frontmatter 的 `name`        |
| `description` | string | 该版本 `SKILL.md` frontmatter 的 `description` |
| `directory`   | string | Skill 目录名                                  |
| `created_at`  | string | 版本创建时间                                     |

## 错误码

| HTTP | type                    | 触发条件                    |
| ---- | ----------------------- | ----------------------- |
| 400  | `invalid_request_error` | 版本号非数字（含 `latest`）      |
| 401  | `authentication_error`  | 缺少或无效的认证令牌              |
| 404  | `not_found_error`       | Skill 不存在，或该版本不存在 / 已删除 |

完整错误信封说明详见 [错误参考](/zh/cloud-agents/api/conventions/errors)。

## 相关

<CardGroup cols={2}>
  <Card title="Agent 技能" icon="sparkles" href="/zh/cloud-agents/skills">
    为 Agent 附加领域专业知识。
  </Card>
</CardGroup>
