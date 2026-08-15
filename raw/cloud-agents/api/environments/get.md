# 获取 Environment

> 根据 ID 获取单个环境的详细信息。

`GET /api/v1/cloud/environments/{environment_id}`

根据 ID 获取单个环境的详细信息。

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

## 路径参数

| 参数               | 类型     | 必选 | 说明                  |
| ---------------- | ------ | -- | ------------------- |
| `environment_id` | string | 是  | 环境的唯一标识（前缀为 `env_`） |

## 示例请求

```bash
curl -s -X GET "https://api.qoder.com/api/v1/cloud/environments/env_019e3bb39b6774d8878cd0b9d237574b" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

```json
{
  "id": "env_019e3bb39b6774d8878cd0b9d237574b",
  "type": "environment",
  "name": "doc-test-env",
  "description": "",
  "config": {
    "type": "cloud",
    "packages": {
      "type": "packages",
      "apt": ["curl"],
      "cargo": [],
      "gem": [],
      "go": [],
      "npm": [],
      "pip": []
    }
  },
  "metadata": {},
  "archived_at": null,
  "created_at": "2026-05-18T15:28:07.017808Z",
  "updated_at": "2026-05-18T15:28:07.017808Z"
}
```

## 响应字段

| 字段            | 类型                                                                                 | 说明                          |
| ------------- | ---------------------------------------------------------------------------------- | --------------------------- |
| `id`          | string                                                                             | 环境唯一标识，前缀为 `env_`           |
| `type`        | string                                                                             | 资源类型，固定值 `"environment"`    |
| `name`        | string                                                                             | 环境名称                        |
| `description` | string                                                                             | 环境描述                        |
| `config`      | [Environment config](/zh/cloud-agents/api/environments/schemas#environment-config) | Environment 配置              |
| `metadata`    | [Metadata 对象](/zh/cloud-agents/api/conventions/schemas#metadata-对象)                | 自定义元数据                      |
| `archived_at` | string\                                                                            | null                        | 归档时间（ISO 8601），未归档时为 `null` |
| `created_at`  | string                                                                             | 创建时间（ISO 8601 格式）           |
| `updated_at`  | string                                                                             | 最后更新时间（ISO 8601 格式）         |

## 错误码

| HTTP | type                   | 说明             |
| ---- | ---------------------- | -------------- |
| 401  | `authentication_error` | 认证失败，PAT 无效或过期 |
| 403  | `permission_error`     | 无权访问此资源        |
| 404  | `not_found_error`      | 指定 ID 的环境不存在   |

## 相关

<CardGroup cols={2}>
  <Card title="云端环境" icon="server" href="/zh/cloud-agents/environments">
    选择 Agent 运行的容器、网络与依赖。
  </Card>
</CardGroup>
