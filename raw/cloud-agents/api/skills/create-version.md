# 创建 Skill 版本

> 为已有 Skill 上传一个新的不可变版本快照。

`POST /api/v1/cloud/skills/{skill_id}/versions`

为已有 Skill 追加一个新版本。每个版本是**完整内容快照**（不是增量），使用 `multipart/form-data` 编码，内容通过 `files` 字段上传，格式与校验规则与 [创建 Skill](/zh/cloud-agents/api/skills/create) 完全相同。

## 请求头

| 头部              | 必选 | 说明                                             |
| --------------- | -- | ---------------------------------------------- |
| `Authorization` | 是  | `Bearer <PAT 或 SAT>`                           |
| `Content-Type`  | 否  | 由 `curl -F` 自动设置为 `multipart/form-data`，无需手动指定 |

## 路径参数

| 参数         | 类型     | 必选 | 说明           |
| ---------- | ------ | -- | ------------ |
| `skill_id` | string | 是  | Skill 的唯一标识符 |

## 请求体（multipart/form-data）

| 字段      | 类型        | 必选 | 说明                                                                                                    |
| ------- | --------- | -- | ----------------------------------------------------------------------------------------------------- |
| `files` | file（可重复） | 是  | 新版本的完整内容：单个 `.zip` 压缩包或裸文件树。包结构规则见 [Skill package](/zh/cloud-agents/api/skills/schemas#skill-package) |

## 示例请求

```bash
# 修改内容后重新打包（顶级目录名与 name 保持不变）
zip -r my-custom-skill-v2.zip my-custom-skill/

curl -X POST "https://api.qoder.com/api/v1/cloud/skills/skill_019e3bba474b73cfaf19eae9b5f5e66d/versions" \
  -H "Authorization: Bearer $QODER_PAT" \
  -F "files=@my-custom-skill-v2.zip"
```

## 示例响应

**HTTP 201 Created**

```json
{
  "id": "skillver_019e3bbb6a25768b9b50ca2f52aa4345",
  "type": "skill_version",
  "skill_id": "skill_019e3bba474b73cfaf19eae9b5f5e66d",
  "version": "1759264410332875",
  "name": "my-custom-skill",
  "description": "自定义 Skill 示例（第二版）",
  "directory": "my-custom-skill",
  "created_at": "2026-05-19T10:12:07.332875Z"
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

| HTTP | type                      | 触发条件                                            |
| ---- | ------------------------- | ----------------------------------------------- |
| 400  | `invalid_request_error`   | 包结构非法、`SKILL.md` 缺失或 frontmatter 非法、解压后超过 50 MB |
| 400  | `invalid_request_error`   | 新版本 `name` 与既有 `name` 不一致                       |
| 401  | `authentication_error`    | 缺少或无效的认证令牌                                      |
| 404  | `not_found_error`         | Skill 不存在或已删除                                   |
| 413  | `request_too_large_error` | 压缩包超过 50 MB                                     |
| 429  | `rate_limit_error`        | 触发限流或配额限制                                       |

## 注意事项

- 新版本创建成功后，Skill 的 `latest_version` 指向新版本，`updated_at` 刷新

完整错误信封说明详见 [错误参考](/zh/cloud-agents/api/conventions/errors)。

## 相关

<CardGroup cols={2}>
  <Card title="Agent 技能" icon="sparkles" href="/zh/cloud-agents/skills">
    为 Agent 附加领域专业知识。
  </Card>
</CardGroup>
