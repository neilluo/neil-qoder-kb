# 更新 Session

> 更新 Forward Session 的标题、metadata 或环境变量。

`POST /api/v1/forward/sessions/{session_id}`

只更新稳定的会话字段；`config` 当前仅支持更新 `environment_variables`。

## 请求头

| Header          | 是否必填 | 说明                 |
| --------------- | ---- | ------------------ |
| Authorization   | 是    | `Bearer <PAT>`     |
| Content-Type    | 是    | `application/json` |
| Idempotency-Key | 否    | 有副作用请求可选的幂等键。      |

## 路径参数

| 参数          | 类型     | 是否必填 | 说明          |
| ----------- | ------ | ---- | ----------- |
| session\_id | string | 是    | Session ID。 |

## 请求体参数

| 参数                            | 类型     | 是否必填 | 说明                                                       |
| ----------------------------- | ------ | ---- | -------------------------------------------------------- |
| title                         | string | 否    | 新的 Session 标题。                                           |
| metadata                      | object | 否    | metadata merge patch；传入的 key 覆盖已有 key，未出现的 key 保留。       |
| config                        | object | 否    | Session 配置更新，当前只允许包含 `environment_variables`。`null` 不合法。 |
| config.environment\_variables | object | 否    | Session 环境变量 key-value，value 必须为 string。`null` 不合法。      |

`config.environment_variables` 更新语义：

- 缺省或 `config` 为 `{}`：不修改环境变量。
- 非空 object：整组替换，未出现的旧 key 会被删除。
- 空 object `{}`：清空环境变量。
- 环境变量名称、保留字与容量限制由运行时校验，不合法时返回 400。

## 示例请求

```bash theme={null}
curl -s -X POST 'https://api.qoder.com/api/v1/forward/sessions/sess_xxx' \
  -H "Authorization: Bearer $QODER_PAT" \
  -H "Content-Type: application/json" \
  -d '{
  "title": "Updated session title",
  "metadata": {
    "source": "mobile",
    "biz_id": "ticket_123"
  },
  "config": {
    "environment_variables": {
      "API_KEY": "sk-xxx",
      "REGION": "cn-hangzhou"
    }
  }
}'
```

## 示例响应

**HTTP 200 OK**

```json theme={null}
{
  "id": "sess_xxx",
  "type": "session",
  "identity_id": "idn_xxx",
  "template": {
    "id": "tmpl_support",
    "type": "template",
    "name": "Support assistant",
    "model": "ultimate",
    "version": 3
  },
  "source_type": "api",
  "status": "idle",
  "title": "Updated session title",
  "metadata": {
    "source": "mobile",
    "biz_id": "ticket_123"
  },
  "config": {
    "environment_variables": {
      "API_KEY": "sk-xxx",
      "REGION": "cn-hangzhou"
    }
  },
  "stats": {
    "active_seconds": 30,
    "duration_seconds": 3600
  },
  "usage": {
    "total_credits": 12.7
  },
  "archived_at": null,
  "created_at": "2026-06-22T10:00:00Z",
  "updated_at": "2026-06-22T12:00:00Z"
}
```

## 响应字段

| 字段  | 类型     | 说明               |
| --- | ------ | ---------------- |
| 返回值 | object | 更新后的 Session 对象。 |

## 错误

| HTTP | Type                    | Code                      | 触发条件                                                             |
| ---- | ----------------------- | ------------------------- | ---------------------------------------------------------------- |
| 400  | `invalid_request_error` | `invalid_request`         | 更新请求体不合法。                                                        |
| 400  | `invalid_request_error` | `invalid_request_body`    | 请求体 JSON 不合法，或 `config`、`config.environment_variables` 为 `null`。 |
| 404  | `not_found_error`       | `session_not_found`       | Session 不存在。                                                     |
| 409  | `conflict_error`        | `session_archived`        | Session 已归档。                                                     |
| 401  | `authentication_error`  | `authentication_required` | PAT 无效或已过期。                                                      |

## 备注

- `resources` 是创建时配置，不能通过本接口修改；如需在会话进行中追加文件资源，请使用添加 Session 资源接口。
- 响应中的 `config.environment_variables` 反映更新后的结果。

## 相关

<CardGroup cols={2}>
  <Card title="获取 Session" icon="file-text" href="/cloud-agents/api/forward/sessions/get" />

  <Card title="归档 Session" icon="archive" href="/cloud-agents/api/forward/sessions/archive" />

  <Card title="添加 Session 资源" icon="plus" href="/zh/cloud-agents/api/forward/sessions/add-resource" />
</CardGroup>
