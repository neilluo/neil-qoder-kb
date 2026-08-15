# 删除 Session 资源

> 从 Session 移除一个资源。

`DELETE /api/v1/cloud/sessions/{session_id}/resources/{resource_id}`

从 Session 移除一个资源。

## 路径参数

| 参数            | 类型     | 说明                         |
| ------------- | ------ | -------------------------- |
| `session_id`  | string | 以 `sess_` 为前缀的 Session ID  |
| `resource_id` | string | 以 `sesr_` 为前缀的 Resource ID |

## 请求头

| 头部              | 必选 | 说明                  |
| --------------- | -- | ------------------- |
| `Authorization` | 是  | `Bearer $QODER_PAT` |

## 示例请求

```bash
curl -X DELETE https://api.qoder.com/api/v1/cloud/sessions/sess_019e392c0d1e74e095d21ea4c6b41def/resources/sesr_0e4323e8f47ba34853f5409e \
  -H "Authorization: Bearer $QODER_PAT"
```

## 示例响应

**HTTP 200 OK**

```json
{
  "id": "sesr_0e4323e8f47ba34853f5409e",
  "type": "session_resource_deleted"
}
```

## 错误码

| HTTP | 类型                     | 触发条件                   |
| ---- | ---------------------- | ---------------------- |
| 401  | `authentication_error` | PAT 无效或过期              |
| 404  | `not_found_error`      | Session 或 resource 不存在 |

**HTTP 404 Not Found**

```json
{
  "type": "error",
  "request_id": "cb80235f-76a2-4ff3-9e28-5aa2da12dc14",
  "error": {
    "type": "not_found_error",
    "message": "Session resource 'sesr_does_not_exist_xxxxxxxxxxxxxxxxxxxxxxx' was not found."
  }
}
```

**HTTP 404 Not Found**

```json
{
  "type": "error",
  "request_id": "cb80235f-76a2-4ff3-9e28-5aa2da12dc14",
  "error": {
    "type": "not_found_error",
    "message": "Session 'sess_does_not_exist_xxxxxxxxxxxxxxxxxxxxxxx' was not found."
  }
}
```

完整错误信封格式见 [错误参考](/zh/cloud-agents/api/conventions/errors)。
