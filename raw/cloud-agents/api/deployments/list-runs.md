# 列出 Deployment Runs

> 列出指定 Deployment 的运行记录。

`GET /api/v1/cloud/deployments/{id}/runs`

列出指定 Deployment 的所有运行记录，按触发时间降序排列（最新在前）。

## 路径参数

| 参数   | 类型     | 说明                       |
| ---- | ------ | ------------------------ |
| `id` | string | Deployment ID（`dep_` 前缀） |

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

## 查询参数

| 参数                 | 类型      | 必选 | 说明                                                           |
| ------------------ | ------- | -- | ------------------------------------------------------------ |
| `limit`            | integer | 否  | 每页最大记录数，默认 20，范围 1-100。超过 100 返回 `400 invalid_request_error` |
| `page`             | string  | 否  | `next_page` 返回的游标值。不能与 `before_id` 或 `after_id` 同时使用         |
| `after_id`         | string  | 否  | 游标分页：返回此 ID 之后的记录                                            |
| `before_id`        | string  | 否  | 游标分页：返回此 ID 之前的记录                                            |
| `triggered_after`  | string  | 否  | 筛选此时间之后触发的运行（ISO 8601）                                       |
| `triggered_before` | string  | 否  | 筛选此时间之前触发的运行（ISO 8601）                                       |

## 示例请求

```bash
curl -X GET "https://api.qoder.com/api/v1/cloud/deployments/dep_019ec55a2b687b3f94eee77dd77e4b2a/runs?limit=5" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

```json
{
  "data": [
    {
      "agent": {
        "id": "agent_019ebb21ef8e7df6a559052c94875160",
        "type": "agent",
        "version": 1
      },
      "created_at": "2026-06-14T08:58:17Z",
      "deployment_id": "dep_019ec55a2b687b3f94eee77dd77e4b2a",
      "error": null,
      "id": "drun_019ec55a68af73028afa5b87931cb2f3",
      "session_id": "sess_019ec55a68b37e1e8d660691af161ab4",
      "trigger_context": {
        "type": "manual"
      },
      "type": "deployment_run"
    }
  ],
  "first_id": "drun_019ec55a68af73028afa5b87931cb2f3",
  "has_more": false,
  "last_id": "drun_019ec55a68af73028afa5b87931cb2f3",
  "next_page": null
}
```

## 响应字段

| 字段          | 类型            | 说明                  |
| ----------- | ------------- | ------------------- |
| `data`      | array         | Deployment Run 对象列表 |
| `first_id`  | string        | 当前页第一条记录的 ID        |
| `last_id`   | string        | 当前页最后一条记录的 ID       |
| `has_more`  | boolean       | 是否还有更多记录            |
| `next_page` | string 或 null | 下一页游标值（无更多时为 null）  |

使用 `next_page` 作为下次请求的 `page` 参数向前翻页。

Run 对象字段说明详见 [手动触发 Deployment](/zh/cloud-agents/api/deployments/run)。

## 错误码

| HTTP | type                   | 触发条件           |
| ---- | ---------------------- | -------------- |
| 401  | `authentication_error` | PAT 无效或过期      |
| 404  | `not_found_error`      | Deployment 不存在 |

完整错误信封说明详见 [错误参考](/zh/cloud-agents/api/conventions/errors)。

## 相关

<CardGroup cols={2}>
  <Card title="获取 Deployment Run" icon="code" href="/zh/cloud-agents/api/deployments/get-run">
    查看单次运行的详细信息。
  </Card>

  <Card title="手动触发 Deployment" icon="play" href="/zh/cloud-agents/api/deployments/run">
    立即触发一次 Deployment 运行。
  </Card>

  <Card title="列出所有 Run" icon="layers" href="/zh/cloud-agents/api/deployments/list-all-runs">
    跨 Deployment 查询所有运行记录。
  </Card>

  <Card title="获取 Deployment" icon="rocket" href="/zh/cloud-agents/api/deployments/get">
    查看 Deployment 配置与状态。
  </Card>
</CardGroup>
