# 下载 Skill 版本内容

> 下载指定 Skill 版本的内容 zip 压缩包。

`GET /api/v1/cloud/skills/{skill_id}/versions/{version}/content`

以 zip 二进制形式直接返回指定版本的完整内容。

## 请求头

| 头部              | 必选 | 说明                   |
| --------------- | -- | -------------------- |
| `Authorization` | 是  | `Bearer <PAT 或 SAT>` |

## 路径参数

| 参数         | 类型     | 必选 | 说明                                                                       |
| ---------- | ------ | -- | ------------------------------------------------------------------------ |
| `skill_id` | string | 是  | Skill 的唯一标识符                                                             |
| `version`  | string | 是  | 版本号，仅接受数字时间戳（规则同 [获取 Skill 版本](/zh/cloud-agents/api/skills/get-version)） |

## 示例请求

```bash
curl -X GET "https://api.qoder.com/api/v1/cloud/skills/skill_019e3bba474b73cfaf19eae9b5f5e66d/versions/1759178010641129/content" \
  -H "Authorization: Bearer $QODER_PAT" \
  -o my-custom-skill.zip
```

## 响应

**HTTP 200 OK** —— 响应体为 zip 二进制流，不是 JSON。

| 响应头                   | 值                            |
| --------------------- | ---------------------------- |
| `Content-Type`        | `application/zip`            |
| `Content-Disposition` | `attachment; filename="..."` |
| `Content-Length`      | zip 文件大小（字节）                 |

zip 包内容带 `<name>/` 顶级目录（即该版本的 skill name），例如：

```
my-custom-skill/
├── SKILL.md
└── templates/
    └── report.md
```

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
