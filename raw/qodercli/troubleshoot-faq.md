# 错误信息与 FAQ

> 常见错误信息、原因与解决方法，以及常见问题解答

本页汇总常见错误信息的含义与解决方法，以及一些常见问题。更细分的排查见各专项排查页。

## 常见错误

### fetch failed / 请求发送失败

网络请求失败，通常与网络或代理有关。

- 检查网络连通性与代理配置，见 [网络、代理与 VPC 问题](/zh/cli/troubleshoot-network)。
- `general.retryFetchErrors`（默认开启）会自动重试部分此类错误。

### 未认证 / 需要登录

当前未登录或凭证失效。

- 运行 `/login` 重新登录，或设置 `QODER_PERSONAL_ACCESS_TOKEN`。
- 详见 [登录与认证问题](/zh/cli/troubleshoot-auth)。

### 命令未找到（command not found: qoder）

`qoder` 不在 `PATH` 中。见 [安装与升级问题](/zh/cli/troubleshoot-install)。

### 权限被拒绝 / 操作被阻止

工具调用被权限系统或 Hook 拦截。

- 用 `/permissions` 查看当前权限模式与规则，必要时调整；也可按 Shift+Tab 切换权限模式。
- 若被 Hook 阻止（退出码 `2`），查看反馈信息，见 [Hooks、MCP 和插件问题](/zh/cli/troubleshoot-extensions)。

### 配置未生效

配置被更高优先级覆盖、需重启，或格式错误。见 [配置不生效](/zh/cli/troubleshoot-config)。

## 常见问题

### 如何查看版本？

```bash
qoder --version
```

### 如何在脚本中非交互运行？

用 `--print`（`-p`），可配合 `--output-format json` 便于程序消费。见 [在脚本中运行](/zh/cli/run-in-scripts)。

### 如何继续上次的会话？

用 `qoder --continue`（`-c`）继续最近会话，或 `--resume`（`-r`）选择历史会话。见 [会话管理](/zh/cli/sessions)。

### 如何切换模型？

命令行用 `-m <模型>`，交互中用 `/model`。见 [选择模型与推理强度](/zh/cli/custom-models)。

### 如何回退到之前的代码或对话？

用 `/rewind` 或 Checkpoint 功能恢复。见 [撤销与恢复](/zh/cli/undo-restore)。

### 如何查看用量与额度？

用 `/usage` 查看用量统计，见 [用量与额度](/zh/cli/usage)。

### 上下文快满了怎么办？

用 `/compact` 主动压缩，或开新会话。见 [性能、上下文与长会话问题](/zh/cli/troubleshoot-performance)。

## 获取更多帮助

- 交互中运行 `/help` 查看帮助，`/docs` 打开文档。
- 用 `/feedback` 提交反馈。
- 启用 `--debug`（`-d`）获取调试日志以定位问题。

## 下一步

- 安装问题：[安装与升级问题](/zh/cli/troubleshoot-install)。
- 登录问题：[登录与认证问题](/zh/cli/troubleshoot-auth)。
- 网络问题：[网络、代理与 VPC 问题](/zh/cli/troubleshoot-network)。
- 性能问题：[性能、上下文与长会话问题](/zh/cli/troubleshoot-performance)。
- 加载问题：[Memory、Skills 和 Agent 未加载](/zh/cli/troubleshoot-loading)。
- 配置问题：[配置不生效](/zh/cli/troubleshoot-config)。
- 扩展问题：[Hooks、MCP 和插件问题](/zh/cli/troubleshoot-extensions)。
