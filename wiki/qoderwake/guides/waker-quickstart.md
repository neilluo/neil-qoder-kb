# QoderWake 快速开始

> 从零开始：安装 QoderWake → 打开控制台 → 创建第一个数字员工 → 发送第一条任务。

## 概述

官方 2026-08 把原「安装与启动」页改版为「**快速入门**」，目标是「完成安装、打开控制台、创建 Waker 并发送第一条任务」。**已经能打开 Web Console 时可直接跳到创建 Waker**。

> ⚠️ **重大变更：Windows 版已正式发布**。2026-06-28 版官方文档写的是「Windows 版本敬请期待，暂未对外开放，请先在 macOS 或 Linux 上使用」；现版已提供 Windows `.exe` 安装程序。 [official-docs] 2026-08-15

## 详细内容

### 系统要求与安装前检查

| 项目 | 建议 |
|------|------|
| 操作系统 | macOS 13.0+、主流 Linux 发行版、**Windows 10+** |
| 内存 | 建议 4 GB+ |
| 磁盘空间 | 至少预留 500 MB |
| 网络 | 需访问模型服务、代码仓库和所用连接器；**企业网络需允许相关 HTTPS 出站连接** |

安装前确认当前用户可以**安装程序、启动后台服务并访问目标工作目录**。

> 现版文档不再单列「本地部署 vs 云端部署」章节，也不再单列 Git 前置工具要求。2026-06-28 快照中的补充信息：推荐部署在 Mac mini 等可长期稳定运行的设备以获得 7×24 体验；云端推荐无影云电脑；Linux 需**启用 GUI 桌面**才能使用本地 Web Console；预置的软件研发类角色需要先准备好 `git` 并确认可正常 `clone`/`pull`/`push`。这些约束**未被现版文档否认，但也不再明示**。 [inferred]

### 安装

**方式一：安装包（macOS / Windows）**

1. 打开 [QoderWake 官网](https://qoder.com.cn/qoderwake)
2. macOS：选「MacOS」→ 按本机芯片选 **ARM64（Apple Silicon）** 或 **X64（Intel）**；Windows：下载 `.exe`
3. macOS 打开 `.dmg` 拖入「应用程序」；Windows 双击按向导安装
4. 启动应用，按提示完成账号授权，等待服务启动并打开 Web Console

> ⚠️ **官网域名已变更**为 `qoder.com.cn/qoderwake`；官方提示「**安装包名称会随版本变化，请始终从官网下载安装**」，因此不再列出固定的 `.dmg` 文件名。 [official-docs]

**方式二：命令行（macOS / Linux）**

```bash
curl -fsSL https://qoder-ide.oss-ap-southeast-1.aliyuncs.com/qoderwake/install.sh | bash
```

执行期间不要关闭终端；出现授权页面时完成授权后返回终端等待结束。

**完成判断**：浏览器打开 Web Console，或终端打印控制台地址；新终端执行 `qoderwake status` 能返回服务状态。

若提示找不到 `qoderwake`，重新打开终端；仍不可用时执行完整路径 `~/.qoderwake/bin/qoderwake login`。

### 登录、检查账号与退出

| 场景 | 命令 |
|------|------|
| 浏览器授权登录 | `qoderwake login` → `qoderwake whoami` |
| **PAT 令牌登录**（无图形桌面 / 浏览器授权不可用） | `QODER_PERSONAL_ACCESS_TOKEN="你的令牌" ~/.qoderwake/bin/qoderwake login --method token` |
| 从文件读取令牌 | `qoderwake login --method file --token-file /path/to/token` |
| 退出 / 切换账号 | `qoderwake logout`，切换时依次 `logout` → `login` → `whoami` 再刷新 Web Console |

- 授权超时后重新执行 `login`
- ⚠️ **不要在截图、任务消息或仓库中保存真实令牌**
- **未登录时仍可使用本地模式**；云端和远程能力需要有效账号

### 启动服务并打开控制台

| 命令 | 使用时机 | 结果判断 |
|------|----------|----------|
| `qoderwake start --open` | 服务未启动 | 启动服务并打开控制台 |
| `qoderwake portal` | 服务已运行，只想打开控制台 | **读取实际端口**；默认 `http://127.0.0.1:19820`，**端口被占用时自动顺延** |
| `qoderwake portal --no-open` | 只打印实际地址、不开浏览器 | 打印的地址可访问 |
| `qoderwake status` | 不确定服务是否运行 | 返回当前服务状态和相关信息 |
| `qoderwake restart --open` | 页面异常、配置或版本更新后 | 服务重启并重新打开控制台 |
| `qoderwake stop` | 正常停止后台服务 | 服务停止，**登录状态保留** |
| `qoderwake stop --force` | 普通停止无效 | 强制停止，**当前任务可能中断** |

> ⚠️ 停止或重启前先确认是否有**进行中的对话任务、自动任务或 WakerFlow**。强制停止可能中断当前执行。 [official-docs]

> 端口「被占用时自动顺延」是重要修正：**不能假定控制台一定在 19820**，应以 `qoderwake portal` 输出为准。

### 创建第一个 Waker

1. 执行 `qoderwake portal`，进入「Waker 管理」→「**新建Waker**」
2. 选择最接近目标职责的预置角色；没有合适角色时选「**自定义角色**」
3. 填写名称和简介，按需上传头像、**选择运行环境**
4. 点击「**保存并启用**」

**完成判断**：新 Waker 出现在「我的Wakers」列表中，卡片名称、简介、环境和状态正确。

若「保存并启用」不可点击，依次检查是否已选择角色、填写名称并完成页面标记为必填的项目。

### 发起第一次对话任务

1. 在新 Waker 卡片点击「**创建对话任务**」，确认 Chat 顶部显示正确的 Waker
2. 涉及文件时选择正确的**工作目录**；需要时添加附件或 `@` 引用上下文
3. 模型保持「**Auto**」，发送一个**只读试运行**任务：

```text
只读取当前目录的 README，不修改文件。
用 5 条以内的要点说明项目用途和启动方式；信息不足时明确指出。
```

4. 出现授权或确认时，**核对操作内容后再处理**
5. 检查结果是否来自所选目录且没有超出要求

> 官方把「**只读试运行**」作为首次上手的标准动作 —— 这是验证工作目录绑定和权限配置是否正确的最低风险手段。 [official-docs]

## 交叉引用

- [[waker]] — 创建的数字员工实体
- [[role]] — 角色模板选择与自定义角色
- [[task-types]] — 三种任务驱动方式（对话 / 自动 / WakerFlow）
- [[waker-config-guide]] — 创建后的完整配置指南
- [[waker-settings]] — 设置项与 `update` / `restart` 命令
- [[waker-daemon]] — 常驻服务与 CLI 命令的实现细节
- [[waker-troubleshooting]] — 安装与启动失败的排查
- [[qw-quickstart]] — QoderWork 的下载与首个任务流程对照

## 来源

- raw/qoderwake/installation.md [official-docs] 2026-08-15
- raw/qoderwake/manage-wakers.md（创建 Waker 与「保存并启用」） [official-docs] 2026-08-15
- raw/_archive/qoderwake/create-waker.md（**源页已于 2026-08 下线**） [official-docs] 2026-06-28
- raw/qoderwake/conversation-tasks.md [official-docs] 2026-08-15
