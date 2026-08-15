# 获取 Deployment Run（全局）

> 无需指定父 Deployment，直接根据 Run ID 获取运行记录。

`GET /api/v1/cloud/deployment_runs/{run_id}`

无需在路径中指定 Deployment ID，直接根据 Run ID 获取单个运行记录。当你已有 Run ID 时，这是一个便捷端点。

## 路径参数

| 参数       | 类型     | 说明                 |
| -------- | ------ | ------------------ |
| `run_id` | string | Run ID（`drun_` 前缀） |

## 请求头

| 头部              | 必选 | 说明             |
| --------------- | -- | -------------- |
| `Authorization` | 是  | `Bearer <PAT>` |

## 示例请求

```bash
curl -X GET "https://api.qoder.com/api/v1/cloud/deployment_runs/drun_019ec55a68af73028afa5b87931cb2f3" \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

返回单个 Deployment Run 对象（结构同嵌套端点）。

```json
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
```

## 错误码

| HTTP | type                   | 触发条件      |
| ---- | ---------------------- | --------- |
| 401  | `authentication_error` | PAT 无效或过期 |
| 404  | `not_found_error`      | Run 不存在   |

完整错误信封说明详见 [错误参考](/zh/cloud-agents/api/conventions/errors)。

## 相关

<CardGroup cols={2}>
  <Card title="获取 Deployment Run" icon="code" href="/zh/cloud-agents/api/deployments/get-run">
    通过 Deployment + Run ID 双重路径获取。
  </Card>

  <Card title="列出所有 Run" icon="layers" href="/zh/cloud-agents/api/deployments/list-all-runs">
    跨 Deployment 查询所有运行记录。
  </Card>

  <Card title="列出 Deployment Run" icon="list" href="/zh/cloud-agents/api/deployments/list-runs">
    按 Deployment 查询运行历史。
  </Card>

  <Card title="获取 Deployment" icon="rocket" href="/zh/cloud-agents/api/deployments/get">
    查看 Deployment 配置与状态。
  </Card>
</CardGroup>
