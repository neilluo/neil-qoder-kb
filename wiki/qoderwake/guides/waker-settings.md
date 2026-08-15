# QoderWake 设置项参考

> 偏好设置、系统设置、网络诊断、环境与设备、更新应用五组设置的可选值、生效范围与验证方法。

## 概述

设置入口是左下角齿轮 → 快捷菜单 →「设置」，左侧分为「偏好设置」「系统设置」「网络诊断」「管理环境与设备」「更新应用」五页。**设置项通常自动保存**，验证方法统一为：修改后切换页面再返回，仍显示新值即保存成功。

这里的设置是**设备级/账号级**的全局配置，与单个 Waker 的项目、权限、连接器配置不在同一层，后者见 [[waker-config-guide]]。

## 详细内容

### 偏好设置

| 设置项 | 生效范围 |
|--------|----------|
| 界面语言 | Web Console 界面 |
| AI 回复语言 | **只影响新会话的默认语言**，不改变已有会话 |
| 主题 | Web Console 界面 |

### 系统设置

| 设置项 | 开启后的行为 | 官方建议 |
|--------|--------------|----------|
| 开机自动启动 | 系统登录时自动启动 QoderWake 后台进程 | 经常使用本地 Waker 或自动任务时开启 |
| 保持系统唤醒 | 对话或自动任务运行期间防止电脑自动睡眠 | 本地长任务、定时任务所在设备建议开启 |
| 允许远端配置管理 | 允许从其他设备修改 Waker、技能和连接器配置 | 有远端管理需求时开启 |

「保持系统唤醒」直接关系到自动任务能否按时触发——本机目录的自动任务要求触发时刻设备**开机、服务运行、未休眠**，排查见 [[automated-trigger]]。

> 开启「允许远端配置管理」后，**认证凭据、Token 和密钥仍保留在本机**；文件和工具能力继续受项目及权限配置限制。这是官方对该开关安全边界的明确表述。 [official-docs]

### 网络诊断

点击「开始诊断」，依次检查三项。失败时展开该项记录摘要和日志：

| 检查项 | 失败时优先排查 |
|--------|----------------|
| Gateway 认证 | 登录是否有效、账号是否正确、**系统时间是否准确** |
| 机器注册 | 本地服务是否运行、当前设备是否完成注册、账号是否一致 |
| Work 回程 | 设备是否在线、企业网络或防火墙是否拦截长连接或回程请求 |

**完成判断**：三项均显示通过。完整排查路径见 [[waker-troubleshooting]]。

### 管理环境与设备

1. 点击「刷新」，核对设备名称、在线状态、版本和 Waker 数量
2. 「添加设备」→ 选择系统并复制命令 → 在目标机器完成安装和登录
3. 返回设备页刷新确认新设备出现；**离线且不是当前设备**的记录可按页面提示移除

设备未出现时，在目标机器上核对服务与账号：

```bash
qoderwake status
qoderwake whoami
```

确认服务已运行且登录的是**同一账号**，再回页面刷新。多设备是 Waker「本机 / 远端」标记的基础，见 [[waker]]。

### 更新应用

页面显示当前运行版本并提供「检查更新」。操作顺序：记录当前版本 → 检查更新并按提示安装 → **确认没有重要任务运行后重启服务**。

命令行等价路径：

```bash
qoderwake update --check   # 只检查
qoderwake update           # 安装
qoderwake restart          # 让新版本生效
```

> ⚠️ **只 `update` 不 `restart`，当前服务仍可能运行旧版本。** 更新已安装但版本未变化时，再次确认服务已重启，并用 `qoderwake status` 核对运行版本。

登录失效但只需继续使用本地模式时：`qoderwake restart --force`。

**完成判断**：重启后「当前版本」显示为目标新版本，且 Web Console、Waker 和任务页面均能正常打开。

### 与底层配置文件的关系

逆向分析发现 `~/.qoderwake/` 下存在 feature-config 开关文件与 `QODERWAKE_HOME` 环境变量覆盖机制。官方文档确认了 `QODERWAKE_HOME` 对日志路径的影响（见 [[waker-observability]]），但**未公开说明设置页开关与配置文件字段的对应关系**，该映射仍为 [reverse-engineering]。

## 交叉引用

- [[waker-daemon]] — `status` / `whoami` / `restart` / `update` 等命令的完整语义
- [[waker-troubleshooting]] — 网络诊断失败项与更新后版本未变化的处理
- [[waker-config-guide]] — 单个 Waker 的项目、权限与能力配置
- [[waker-observability]] — 日志路径与 `QODERWAKE_HOME`
- [[automated-trigger]] — 「保持系统唤醒」对定时触发的影响
- [[waker]] — 本机 / 远端设备标记
- [[waker-best-practices]] — 更新应用后的试运行建议

## 来源

- raw/qoderwake/settings.md [official-docs] 2026-08-15
- raw/qoderwake/troubleshooting.md（网络诊断失败项） [official-docs] 2026-08-15
- raw/qoderwake/installation.md（多设备安装） [official-docs] 2026-08-15
- ~/.qoderwake/ 目录结构与 feature-config [reverse-engineering] 2026-06-30
