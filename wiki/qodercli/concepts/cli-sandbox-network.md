# CLI Sandbox & Network — 沙箱隔离与网络环境

> 沙箱把命令执行限制在受控的文件系统与网络边界内（6 种后端），网络层面则涉及代理、自定义证书、DNS 顺序与无图形界面判定；两者共同决定"Qoder 能碰到什么、能连到哪里"。

## 概述

沙箱与权限是**两套互补机制**：权限决定「这个动作要不要问你」，沙箱决定「这个动作即使被放行，能造成多大破坏」。无人值守（`auto` / `bypass_permissions`）场景下沙箱是最后一道防线，见 [[cli-permission-model]]。

网络部分则解决企业环境三大常见障碍：代理、自签证书、DNS 解析顺序。

## 详细内容

### 启用沙箱

```bash
qoder -s          # 或 --sandbox
```

**`-s, --sandbox` 是布尔开关，不接受后端名。** 想指定后端要用配置文件或环境变量。

启用与后端选择的**优先级**：

```
环境变量 > 命令行参数 > 配置文件
```

这个顺序和大多数 CLI 相反（通常命令行最高），排障时容易踩坑：如果 shell 里残留了 `QODER_SANDBOX*` 变量，命令行参数会被它盖掉。

### 6 种后端

| 后端 | 平台 | 是否被自动检测 |
| --- | --- | --- |
| `sandbox-exec` | macOS（系统原生） | ✔ macOS 首选 |
| `docker` | 跨平台 | ✔ |
| `podman` | 跨平台 | ✔（`docker` 之后） |
| `runsc`（gVisor） | Linux | ✘ 必须显式指定 |
| `lxc` | Linux | ✘ 必须显式指定，且**容器需预先创建** |
| `windows-native` | Windows（系统原生） | ✔ |

**自动检测顺序**：macOS 上优先 `sandbox-exec`；其他平台依次探测 `docker` → `podman`。`runsc` 与 `lxc` 永远不会被自动选中。

原生后端（`sandbox-exec` / `windows-native`）**不需要镜像**，启动开销远小于容器后端；容器后端隔离更彻底但需要拉镜像。

### 文件系统隔离

默认只把**当前工作区**挂载为可读写，工作区之外默认不可写。

需要额外授权路径时用 `tools.sandboxAllowedPaths`：

```json
{
  "tools": {
    "sandboxAllowedPaths": ["/opt/toolchain", "~/.cache/pnpm"]
  }
}
```

也支持对象形式（在对象里用 `allowedPaths` 键），便于同时携带其他沙箱参数。

典型需要额外挂载的场景：全局包缓存（pnpm / npm / Go module cache）、系统工具链、共享数据集。挂载缓存目录能显著缩短沙箱内构建时间。

### 网络隔离

```json
{
  "tools": {
    "sandboxNetworkAccess": false
  }
}
```

**默认 `false`——沙箱内默认没有网络。** 这是最常见的"沙箱里 `npm install` 失败"的原因。

需要受控出网时可以走代理命令：

```bash
export QODER_SANDBOX_PROXY_COMMAND="<启动代理的命令>"
```

这样既保持沙箱不直接触网，又能通过一个可审计的代理放行白名单流量。

### 镜像配置

| 方式 | 说明 |
| --- | --- |
| 配置项 `image` | 指定容器后端使用的镜像 |
| `QODER_SANDBOX_IMAGE` | 覆盖当次运行的镜像 |
| `QODER_SANDBOX_IMAGE_DEFAULT` | 设定默认镜像 |

### 工具级沙箱

```json
{
  "security": {
    "toolSandboxing": false
  }
}
```

默认 `false`，**改后需重启**。开启后单个工具调用也会进入沙箱执行，粒度比整会话沙箱更细。

### 沙箱相关环境变量

| 变量 | 作用 |
| --- | --- |
| `QODER_SANDBOX` | 启用沙箱 / 指定后端（优先级最高） |
| `QODER_SANDBOX_IMAGE` | 本次运行使用的镜像 |
| `QODER_SANDBOX_IMAGE_DEFAULT` | 默认镜像 |
| `QODER_SANDBOX_PROXY_COMMAND` | 沙箱出网代理命令 |
| `SANDBOX` | **由沙箱注入**，供进程内检测"我是否已在沙箱中"，用于避免嵌套沙箱 |

`SANDBOX` 是唯一由沙箱写入而非用户设置的变量。写 Hook 或脚本时可以用它做幂等判断，见 [[cli-hook-system]]。

### 网络：代理

三个标准变量，**大小写两种形式都识别**：

```bash
export HTTP_PROXY=http://proxy.corp:8080
export HTTPS_PROXY=http://proxy.corp:8080
export NO_PROXY=localhost,127.0.0.1,.corp.internal
```

两个要点：

- **启动时读取，改完必须重启** Qoder 才生效
- **启用沙箱时，代理设置会被转发进沙箱**——不需要在沙箱内重复配置

### 网络：自定义 / 企业证书

| 变量 | 说明 |
| --- | --- |
| `NODE_EXTRA_CA_CERTS` | 追加信任的 CA 证书（推荐，不覆盖系统根） |
| `SSL_CERT_FILE` | 指定证书文件 |

企业 TLS 中间盒（MITM 代理）导致的证书错误基本都由这两个变量解决。

### 网络：DNS 解析顺序

```json
{
  "advanced": {
    "dnsResolutionOrder": "ipv4first"
  }
}
```

**需重启**。IPv6 环境下连接超时、但 IPv4 正常时改这个。

### 网络：无图形界面判定

Qoder 会判断当前环境有没有浏览器可用（影响 OAuth 登录是否走设备码流程）。**以下 5 个条件任一满足即视为无图形界面**：

1. 设置了 `CI`
2. `BROWSER=www-browser`
3. `DEBIAN_FRONTEND=noninteractive`
4. 设置了 `SSH_CONNECTION`
5. Linux 下 `DISPLAY`、`WAYLAND_DISPLAY`、`MIR_SOCKET` 全部未设置

这解释了一个常见困惑：本地 SSH 到开发机后登录方式和本机不一样——因为 `SSH_CONNECTION` 触发了无图形界面路径。相关登录流程见 [[cli-authentication]]。

### 与 CI / 无人值守的组合

推荐组合：**沙箱 + `auto` 权限模式 + 明确的 `sandboxAllowedPaths`**，而不是 `bypass_permissions` 裸跑。CI 场景的完整参数见 [[cli-scripting]]。

## 交叉引用

- [[cli-permission-model]] — 权限管"要不要问"，沙箱管"能造成多大破坏"，两者互补
- [[cli-authentication]] — 无图形界面判定如何影响登录流程
- [[cli-scripting]] — CI / Headless 场景下沙箱与权限的推荐组合
- [[cli-config-scope]] — `tools.*` / `security.*` / `advanced.*` 配置写在哪一层
- [[cli-troubleshooting]] — 代理、证书、DNS、沙箱无网络的具体排查步骤
- [[cli-tool-mcp]] — 工具调用与 MCP 服务器在沙箱中的行为
- [[cli-hook-system]] — 用 `SANDBOX` 变量避免 Hook 嵌套执行
- [[cli-reference-index]] — 全部 `QODER_SANDBOX*` 与网络环境变量速查

## 来源

- raw/qodercli/sandbox.md [official-docs] 2026-08-15
- raw/qodercli/network.md [official-docs] 2026-08-15
- raw/qodercli/settings-reference.md [official-docs] 2026-08-15
- raw/qodercli/troubleshoot-network.md [official-docs] 2026-08-15
