# Qoder Desktop 排障手册

> 按症状索引的 Qoder IDE 故障排查入口，覆盖启动/登录、网络与代理、MCP 服务、终端执行异常、资源占用与崩溃五大类问题。

## 概述

Qoder IDE 的故障绝大多数落在四个层面：**进程能不能起来**（安装路径/安全软件）、**网络能不能通**（api*.qoder.sh + 代理）、**外部依赖装没装**（Node/npx、uv/uvx、jq、shell integration）、**本地 shell 环境干不干净**（主题、执行策略）。本页把官方 4 篇排障文档重组为症状 → 定位 → 处置的查表结构，作为 Desktop 命名空间的排障总入口。

## 详细内容

### 症状总索引

| 症状 | 首要怀疑 | 跳转 |
|------|----------|------|
| 卡在 "Qoder IDE starting" | 网络不通 / 安装路径受限 | [启动与登录](#启动与登录) |
| 登录失败 / permission denied | 会话过期、域名被拦、防火墙 | [启动与登录](#启动与登录) |
| "不兼容的程序"、根本起不来 | 企业策略禁止 C 盘可执行文件 | [启动与登录](#启动与登录) |
| 响应极慢 / 长时间无返回 | VPN、企业网关、模型档位 | [网络与代理](#网络与代理) |
| `exec: "npx": executable file not found` | 未装 Node.js ≥18 | [MCP 问题](#mcp-问题) |
| `exec: "uvx": executable file not found` | 未装 uv | [MCP 问题](#mcp-问题) |
| `failed to initialize MCP client: context deadline exceeded` | 配置错 / 下载被拦 | [MCP 问题](#mcp-问题) |
| MCP 服务器列表一直转圈 | 客户端状态异常 | 重启 Qoder IDE |
| 模型不调用 MCP 工具 | 处于 Ask 模式或服务未连接 | [MCP 问题](#mcp-问题) |
| 终端起不来 / 命令无输出 | shell 不受支持或未装 shell integration | [终端执行异常](#终端执行异常) |
| 输出乱码、`ESC[1m` 转义序列 | Powerlevel10k / Oh My Zsh 主题 | [终端执行异常](#终端执行异常) |
| CPU / 内存飙高 | 大仓索引 | 配 `.qoderignore` 后重启 |
| "extension host terminated unexpectedly 3 times" | 内存泄漏 / 安全软件 | [崩溃与资源](#崩溃与资源) |

### 启动与登录

**连通性自检**（返回 `pong` 即网络可达）：

```bash
curl https://api1.qoder.sh/algo/api/v1/ping
# {hosts} 可换 api1.qoder.sh / api2.qoder.sh / api3.qoder.sh
```

处置顺序（从低成本到高成本）：

1. **升级 + 确认平台**：macOS 11.0+、Windows 10/11（64 位、x86_64 兼容 CPU）。
2. **网络**：把 `api1.qoder.sh` `api2.qoder.sh` `api3.qoder.sh` 加白名单；需代理时格式为 `http(s)://用户名:密码@代理服务器地址:端口`；刷 DNS —— Windows `ipconfig /flushdns`，macOS `sudo killall -HUP mDNSResponder`。
3. **清本地缓存**：结束 Qoder 进程 → 删除 `.qoder` 目录（Windows `C:\Users\<user>\.Qoder`、`C:\Users\<user>\AppData\Local\Programs\Qoder\`；macOS `/Applications/Qoder.app`）→ 重启，目录会重新生成。
4. **手动启动拿报错**：进入 `.qoder/bin/<version>/<arch>/` 执行 `Qoder.exe start`（macOS 为 `Qoder start`），再登录。
5. **安装路径受限**：右下角 Qoder 图标 → **高级设置** → 把解压路径移到非 C 盘、且以一个空文件夹结尾 → 重启。
6. **防火墙 / 安全软件白名单**（Qoder.exe 在跑但登录失败时最常见）：
   - Windows：`C:\Users\<user>\AppData\Local\Programs\Qoder\resources\app\resources\bin\<version>\<arch>\Qoder.exe` 与 `C:\Users\<user>\.qoder\bin\qoder.exe`
   - macOS：`/Applications/Qoder.app/Contents/Resources/app/resources/bin/<version>/<arch>/Qoder`
   - 路径：控制面板 → 系统和安全 → Windows Defender 防火墙 → 允许的应用 → 允许其他应用。
7. **企业二进制执行限制**：部分企业环境直接阻止可执行文件运行，需联系 IT 放开权限。

**Windows 诊断脚本**：下载官方 `windows_qoder.bat`（[下载地址](https://qoder-ide.oss-ap-southeast-1.aliyuncs.com/Diagnosis/windows_qoder.bat)），**以管理员权限**双击运行，等待完全执行完毕。产出 `qoder-diagnosis_YYYYMMDD_HHMMSS.zip`，内含 `Qoder_Log_YYYYMMDD_HHMMSS.txt`（含 `qoder.log` 最后 80 行）以及 `.qoder` 目录结构与文件大小清单，可整包发给官方支持。脚本关键输出段：

| 输出段 | 判读 |
|--------|------|
| `[Network Settings 0x0 means proxy is disabled]` | 确认代理是否符合预期 |
| `[Version Test]` / `[Start Qoder IDE]` | 版本 + 公共服务器连通性；显示 `failed` 时用报错里的 URL 去配代理 |
| `[Operating System Information]` | 校验 OS 版本与 CPU 是否满足要求 |

### 网络与代理

- 支持 **HTTP / HTTPS / SOCKS5** 三类代理，在 Qoder IDE 设置内配置，必须带完整协议与端口（详见 [[desktop-quickstart]]）。改完设置需**完全退出并重启**。
- 慢/卡的标准上报材料：① 设置 → 网络 → 运行诊断的完整结果；② 是否走 VPN/代理/企业网；③ 换不同档位模型对比响应速度（见 [[desktop-model-system]]）；④ 出现延迟的具体 prompt + 时间戳；⑤ 帮助 → 切换开发者工具 → 控制台错误日志截图；⑥ 问题是全项目复现还是单工作区；⑦ 同网络其他用户是否可复现。以上通过「问题上报」提交。
- 触发"已达使用上限"提示：轻量免费模型有日/月额度，切到 Auto 等档位；无 Credits 则需升级订阅。

### MCP 问题

| 错误 | 原因 | 处置 |
|------|------|------|
| `failed to start command: exec: "npx": executable file not found in $PATH` | 未装 Node.js 或不在 PATH | 装 Node.js **V18+**（含 npm V8+）。Windows 用 [nvm-windows](https://github.com/coreybutler/nvm-windows)：`nvm install 22.14.0 && nvm use 22.14.0`；macOS：`brew update && brew install node`。用 `node -v` / `npx -v` 验证 |
| `failed to start command: exec: "uvx": executable file not found in $PATH` | 未装 uv | Windows：`powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 \| iex"`；macOS/Linux：`curl -LsSf https://astral.sh/uv/install.sh \| sh`；用 `uv --version` 验证 |
| `failed to initialize MCP client: context deadline exceeded` | 参数配置错 / 资源下载失败 / 企业安全策略拦截 | UI 点**复制完整命令** → 在终端手工执行拿详细报错 → 按报错修（如 Redis 连接 URL 写错）；若是 Node.js 被企业安全工具拦，把 Node 进程加白名单 |
| MCP 工具调用报错或行为异常 | 缺 `API_KEY` / `TOKEN`（MasterGo、Figma 等） | Qoder IDE 设置（`⌘⇧,` / `Ctrl+Shift+,`）→ MCP → 目标服务器 **Edit** → 检查 **Arguments** → 改正后重连 |
| 模型完全不调用 MCP 工具 | ① 未打开项目目录时默认落到 Ask 模式，Ask 不支持 MCP 工具；② 服务器断连 | ① 打开项目目录并切到 Agent 模式；② 点 **Retry** 图标自动重启服务器 |
| 服务器列表一直加载中 | 客户端状态异常 | 重启 Qoder IDE |

> 命名最佳实践：避免给 MCP 服务器和工具起过于相似的名字（如 `TextAnalyzer-Pro` 与 `TextAnalyzer-Plus` 各带一个 `fetchText`），否则模型选工具时会产生歧义。配置细节见 [[desktop-mcp]]。

### 终端执行异常

Agent 的终端执行强依赖本地 shell 配置，表现为「终端起不来 / 命令不执行 / 没有输出」。

**第一步：换成受支持的 shell**。`⌘⇧P` / `Ctrl+Shift+P` → `Terminal: Select Default Profile` → 选 Linux/macOS 的 `bash` `fish` `pwsh` `zsh`，或 Windows 的 `Git Bash` `pwsh` → **完全关闭并重开** IDE。

**第二步：手工装 shell integration**（终端集成仍失败时）：

```bash
# ~/.zshrc
test "$TERM_PROGRAM" = "vscode" && . "$(code --locate-shell-integration-path zsh)"
# ~/.bashrc
test "$TERM_PROGRAM" = "vscode" && . "$(code --locate-shell-integration-path bash)"
# ~/.config/fish/config.fish
string match -q "$TERM_PROGRAM" "vscode"; and . (code --locate-shell-integration-path fish)
```

```powershell
# $Profile
if ($env:TERM_PROGRAM -eq "vscode") { . "$(code --locate-shell-integration-path pwsh)" }
```

改完保存并**完全重启** IDE。仍无输出时点 **Terminate Terminal** 关掉当前终端会话再重跑命令，刷新连接可解决临时性问题。

**Windows 专属**：

| 场景 | 处置 |
|------|------|
| Git Bash | 装 [Git for Windows](https://git-scm.com/downloads/win) → 重开 IDE → 命令面板 `Terminal: Select Default Profile` → 选 Git Bash |
| PowerShell 版本低 | `$PSVersionTable.PSVersion` 低于 7 则升级到 PowerShell 7+ |
| 执行策略限制 | `Get-ExecutionPolicy`：`RemoteSigned`/`Unrestricted`/`Bypass` 通常无需改；`Restricted`/`AllSigned` 需管理员 PowerShell 执行 `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser`（按 `Y` 确认后重启 IDE） |
| WSL | 在 `~/.bashrc` 加 `. "$(code --locate-shell-integration-path bash)"` → `source ~/.bashrc` |

**输出乱码 / 转义序列 / 截断**：根因是 Powerlevel10k、Oh My Zsh、自定义 fish 主题等个性化 prompt。推荐用 Agent 专用环境变量 `QODER_AGENT` 做条件降级（长期方案）：

```bash
# ~/.zshrc —— Agent 终端不加载 Powerlevel10k
if test -n "$QODER_AGENT"; then
  :  # 跳过主题初始化以获得更好的兼容性
else
  test -r ~/.p10k.zsh && source ~/.p10k.zsh
fi

# ~/.bashrc —— Agent 终端回退到简单提示符
if test -n "$QODER_AGENT"; then
  PS1='\u@\h \W \$ '
fi
```

临时方案是直接注释主题相关配置，重启验证后再逐项启用以定位冲突组件。沙箱与权限升级引发的执行失败另见 [[desktop-execution-env]]。

### 崩溃与资源

| 问题 | 处置 |
|------|------|
| CPU / 内存占用过高 | 大仓索引期正常偏高；把无需索引的目录/模式写进项目根 `.qoderignore`（语法同 `.gitignore`），**编辑后必须重启 IDE**。索引上限与规则见 [[desktop-context-engineering]] |
| `extension host terminated unexpectedly 3 times within the last 5 minutes` | 疑似内存泄漏。用 [extension bisect](https://code.visualstudio.com/blogs/2021/02/16/extension-bisect) 确认是否 Qoder 引起 → 重装并重启 → Windows 上确认安全软件未拦截 |

上报崩溃时附：OS 与 Qoder 版本、复现步骤、`qoder --verbose` 的详细日志；需要 dump 时运行 `qoder --crash-reporter-directory <directory>` 复现后交出 `.dmp` 文件。

### 边界与合规类常见疑问

- **支持平台**：macOS 11.0+、Windows 10/11。增强体验语言：JavaScript、TypeScript、Python、Go、C/C++、C#、Java。
- **代码是否被存储**：Qoder IDE 不存储也不分享代码；补全过程会用到代码上下文但不留存。仅在你主动点赞/点踩反馈时，聊天记录（不含实际代码）可能被匿名化用于算法改进。生成代码仅作参考，需自行审查。
- **账号与试用**：Pro 试用 2 周 / 300 Credits，每人限一个账户、不支持虚拟机；因"创建过多免费试用账户"被暂停可在官网 Settings → Usage 顶部横幅点 **Reactivate Account**（会清零剩余 Pro Trial Credits）。试用结束前升级付费方案（Teams 除外）时，剩余试用 Credits 转为保留原到期日的 Credit Pack。
- **Teams**：每席位 2000 Credits，**不可组织内共享**、周期结束清零；周期中途加入按比例分配额度；登录报"加入组织失败"= 组织席位已用尽，需管理员加购。计费与席位细节见 [[acct-billing-model]]。
- 仍无法自助解决时联系 contact@qoder.com，附诊断 ZIP 或 `Qoder_Log_*.txt`。

## 交叉引用

- [[desktop-quickstart]] — 安装、登录与网络代理配置的正向流程
- [[desktop-mcp]] — MCP 传输类型与配置格式，报错前先核对配置
- [[desktop-execution-env]] — 终端命令的分层安全模型与沙箱依赖（Linux 需 `bwrap`）
- [[desktop-context-engineering]] — 索引上限、`.qoderignore` 与 CPU 占用的关系
- [[desktop-model-system]] — 换模型档位排查响应慢，以及免费模型额度限制
- [[cli-troubleshooting]] — Qoder CLI 侧排障；IDE 与 CLI 共享 `~/.qoder/` 配置，凭证与代理问题常同源
- [[acct-billing-model]] — Credits、订阅方案与席位计费口径

## 来源

- raw/qoderdesktop/troubleshooting/troubleshooting-guide.md [official-docs] 2026-08-15
- raw/qoderdesktop/troubleshooting/common-issue.md [official-docs] 2026-08-15
- raw/qoderdesktop/troubleshooting/mcp-common-issue.md [official-docs] 2026-08-15
- raw/qoderdesktop/troubleshooting/terminal-execution-exceptions.md [official-docs] 2026-08-15
- raw/qoderdesktop/user-guide/configure-network-proxy.md [official-docs] 2026-08-15
