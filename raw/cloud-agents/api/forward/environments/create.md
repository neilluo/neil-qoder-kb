# 创建 Environment

> 创建可供 Agent Session 使用的运行环境配置。

# 创建 Environment

## 描述

创建可供 Agent Session 使用的运行环境配置。

## 路径

`POST /api/v1/forward/environments`

## 请求头

| 头部                | 必选 | 说明                          |
| ----------------- | -- | --------------------------- |
| `Authorization`   | 是  | `Bearer <PAT 或 SAT>`        |
| `Content-Type`    | 是  | `application/json`          |
| `Idempotency-Key` | 否  | 建议创建请求携带。相同 key 和相同请求可安全重试。 |

## 请求体

| 字段            | 类型     | 必选 | 说明                                                                |
| ------------- | ------ | -- | ----------------------------------------------------------------- |
| `name`        | string | 是  | Environment 名称；去除首尾空白后不能为空。                                       |
| `description` | string | 否  | 描述。                                                               |
| `config`      | object | 否  | Environment 配置对象；省略时默认使用 `{"type":"cloud"}`。显式传入时不能为 `null` 或空对象。 |
| `metadata`    | object | 否  | 自定义元数据；省略时为 `{}`，显式传入时不能为 `null`。                                 |

### `config` 字段

| 字段             | 类型     | 必选 | 说明                                                       |
| -------------- | ------ | -- | -------------------------------------------------------- |
| `type`         | string | 是  | `cloud` 或 `self_hosted`。仅当整个 `config` 省略时，才默认使用 `cloud`。 |
| `packages`     | object | 否  | `cloud` Environment 的预装包声明，见下文。不能为 `null`。               |
| `setup_script` | string | 否  | sandbox 准备阶段执行的 shell 脚本，最大 64 KB。                       |

`self_hosted` Environment 只允许 `type` 和可选的 `setup_script`；传入 `packages` 或其他不支持的字段会返回 400。

### `config.packages`

`packages` 是“包管理器名称 → 软件包规格字符串数组”的映射。当前实际执行安装的管理器为：

| key   | 安装命令示意                         | 示例                  |
| ----- | ------------------------------ | ------------------- |
| `apt` | `apt-get install -y <package>` | `["git", "curl"]`   |
| `npm` | `npm install -g <package>`     | `["pnpm@9"]`        |
| `pip` | `pip install <package>`        | `["PyYAML==6.0.1"]` |

每个 value 都必须是字符串数组。响应中的 `packages.type` 固定为 `packages`，仅用于响应展示，
创建请求中不要传入该字段。未声明的 package manager 数组会在响应中补为 `[]`。

### `config.setup_script`

`setup_script` 在 Session 使用该 Environment、准备 sandbox 时执行：

- 在 `packages` 安装结束后运行；
- 使用 `/bin/bash -lc`；
- 最长 64 KB，执行超时 10 分钟；
- 非零退出会导致本次 sandbox 准备失败；
- 同一个 sandbox 中成功执行后不会重复运行，sandbox 回收重建后会再次执行。

### `metadata`

- 调用方通常最多提交 15 个自定义键值对；
- key 最长 64 个字符；
- value 必须是字符串，最长 512 个字符。

## 示例请求

```bash
curl -sS --fail-with-body \
  -X POST "https://api.qoder.com/api/v1/forward/environments" \
  -H "Authorization: Bearer $QODER_PAT" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "dev-env",
    "description": "Development environment",
    "config": {
      "type": "cloud"
    },
    "metadata": {
      "source": "console"
    }
  }'
```

### 带 packages 和 setup script 的请求

```bash
curl -sS --fail-with-body \
  -X POST "https://api.qoder.com/api/v1/forward/environments" \
  -H "Authorization: Bearer $QODER_PAT" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "doc-test-env-with-setup",
    "config": {
      "type": "cloud",
      "packages": {
        "npm": ["pnpm@9"]
      },
      "setup_script": "set -euo pipefail\n[ -d /workspace/.git ] || git clone https://github.com/me/repo /workspace\ncd /workspace && pnpm install --frozen-lockfile"
    }
  }'
```

## 示例响应

HTTP `201 Created`

```json
{
  "id": "env_xxx",
  "type": "environment",
  "name": "dev-env",
  "description": "Development environment",
  "config": {
    "type": "cloud",
    "packages": {
      "type": "packages",
      "apt": [],
      "cargo": [],
      "gem": [],
      "go": [],
      "npm": [],
      "pip": []
    }
  },
  "metadata": {
    "source": "console",
    "created_by": "forward"
  },
  "archived_at": null,
  "created_at": "2026-07-23T10:00:00Z",
  "updated_at": "2026-07-23T10:00:00Z",
  "identity_id": null
}
```

## 响应字段解释

| 字段            | 类型          | 说明                                |
| ------------- | ----------- | --------------------------------- |
| `id`          | string      | Environment ID。                   |
| `type`        | string      | 固定为 `environment`。                |
| `name`        | string      | Environment 名称。                   |
| `description` | string      | Environment 描述。                   |
| `config`      | object      | 规范化后的 Environment 配置。             |
| `metadata`    | object      | Environment 元数据。                  |
| `archived_at` | string/null | UTC 归档时间；新建 Environment 为 `null`。 |
| `created_at`  | string      | 创建时间，RFC 3339 格式。                 |
| `updated_at`  | string      | 最后更新时间，RFC 3339 格式。               |
| `identity_id` | string/null | Forward 归属身份。                     |

## 错误码

| HTTP        | type                    | 触发条件                                                        |
| ----------- | ----------------------- | ----------------------------------------------------------- |
| 400         | `invalid_request_error` | `name` 缺失或为空，请求体不是合法 JSON，或者 `config` / `metadata` 不符合上述约束。 |
| 401         | `authentication_error`  | 缺少或无效的认证令牌。                                                 |
| 403         | `permission_error`      | 当前调用方无权访问该资源。                                               |
| 409         | `conflict_error`        | `Idempotency-Key` 对应不同请求，或创建流程处于需要人工恢复的中间状态。                |
| 413         | `invalid_request_error` | 请求体超过服务允许的大小。                                               |
| 429         | `rate_limit_error`      | 当前调用方超过接口限流。                                                |
| 500/502/503 | `api_error`             | Forward 或依赖服务失败。                                            |
