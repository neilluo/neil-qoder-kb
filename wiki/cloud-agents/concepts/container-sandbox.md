# 容器沙箱（规格与资源限制）

> 云端（`cloud`）[[environment]] 的 Session 运行在隔离容器中。本页汇总操作系统、预装工具、资源限制、目录布局与网络出口。

## 概述

每个 [[session]] 运行在独立的容器沙箱里：预装常见语言与工具链、工作目录为 `WORK_DIR=/data`、磁盘约 24h 回收、出站网络经固定 IP 段。本页汇总规格、目录布局、执行身份与网络行为——注意官方现已明确规格「取决于实际运行环境」，不再是承诺值。

## 操作系统与预装

- **OS**：Ubuntu 22.04 LTS (Jammy)。官方 2026-08-15 起改口：**CPU 架构 / 内核版本 / 容器引擎可能因运行环境而异**，不要硬编码（旧文档曾明列 x86_64 / Linux 5.10.134 / LIFSEA）
- **系统工具**：git、curl、wget、jq、vim、ssh (OpenSSH)、make、**cmake**、**gcc**、**ripgrep**、tar、unzip、`gh` CLI
- **语言运行时**：Python 3.12、Node.js 20、Go 1.22、**Java 21**、**Ruby 3.3**、**PHP 8.3**、**Rust stable**
- 额外依赖经 [[environment]] 的 `config.packages`（apt/npm/pip）与 `setup_script` 安装

> 注：内置 Rust / Ruby / Go 运行时虽已预装，但 `config.packages` 的 `cargo`/`gem`/`go` 字段**不能**用于安装依赖（见 [[environment]]）—— 请用 `setup_script`。

## 资源限制

> ⚠️ **2026-08-15 变更**：官方现明确资源规格与超时「**取决于实际运行环境，不要依赖固定规格**」。下表为 2026-07-21 文档值，**仅作量级参考**，不再是承诺值。

| 资源 | 旧文档值（仅参考） | 说明 |
|------|------|------|
| CPU | 4 vCPU | — |
| 内存 | 8 GB | 超限 OOM Kill |
| 磁盘 | 25 GB | overlay，约 18 GB 可用 |
| 执行时长 | 30 分钟 | 单次 Turn 上限 |

工程建议：不要把任务拆分粒度构建在固定 vCPU/内存上；需确定规格时用 [[self-hosted-environment]]。

## 目录与执行身份

- `WORK_DIR=/data`；Agent 工具**默认从 `/data` 运行**（旧文档曾称默认 cwd 为 `/app`）；官方建议工作产物放 `/data/workspace/`
- 上传文件默认挂 `/mnt/session/uploads/<file_id>`（见 [[file]]）；Memory 挂 `/data/.qoder/awareness/<path>`（见 [[memory-store]]）
- **执行用户与 `HOME`/`USER`/`SHELL`/`LANG` 「可能因运行环境或自定义镜像而异」—— 不要依赖固定 UID 或 root 身份**（旧文档曾称一律 root、`HOME=/data`、`LANG=en_US.UTF-8`）
- 脚本内需要路径时请读 `$WORK_DIR` 而非写死 `/data`；[[vault]] 凭证仍以环境变量注入

## 文件持久化（24h 回收）

- 同一 Session 内文件跨 Turn 保持
- **容器临时存储仅保留 24 小时**：超 24h 未活跃的 Session，其磁盘可能被回收
- 磁盘回收 ≠ Session 终止：Session 仍可继续对话，平台按需重建容器，但磁盘上的文件（git clone 代码、中间产物）会丢失
- 需长期保存的产物应经 [[file]] API 上传

## MCP 出站 IP

Agent 调用 MCP 工具的出站连接使用**固定 IP 网段 `8.216.144.48/28`**，可加入 MCP Server 防火墙白名单。该段**仅**用于 MCP 出口，与沙箱 `unrestricted`/`allowed_hosts` 网络模式的公网出口段**不重叠**；变更前会提前公告。

## 交叉引用

- [[environment]] — 依赖安装、setup_script 与 networking 现状
- [[ca-billing]] — 沙箱活跃时长计费
- [[self-hosted-environment]] — 自托管环境（不使用本容器，规格自控）
- [[file]] / [[memory-store]] — 挂载路径；[[github-integration]] — 仓库克隆与磁盘回收
- [[tools]] — MCP 工具出站；[[api-conventions]]

## 来源

- raw/cloud-agents/container-reference.md [official-docs] 2026-08-15
- raw/cloud-agents/ip-addresses.md [official-docs] 2026-08-15（MCP 固定出站网段 `8.216.144.48/28`、仅 MCP 出口不与沙箱公网出口复用、防火墙白名单、变更前公告）
- raw/cloud-agents/api/environments/schemas.md [official-docs] 2026-08-15（`config.packages` 仅 apt/npm/pip 可安装；setup_script 执行时机与 10 分钟超时）
