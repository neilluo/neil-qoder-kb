# 同步API

<cite>
**本文引用的文件**
- [scripts/sync-docs.sh](file://scripts/sync-docs.sh)
- [scripts/ingest.sh](file://scripts/ingest.sh)
- [SCHEMA.md](file://SCHEMA.md)
- [raw/cloud-agents/overview.md](file://raw/cloud-agents/overview.md)
- [raw/qoderwake/overview.md](file://raw/qoderwake/overview.md)
- [wiki/log.md](file://wiki/log.md)
- [scripts/regression.py](file://scripts/regression.py)
- [tests/regression-cases.yaml](file://tests/regression-cases.yaml)
</cite>

## 目录
1. [简介](#简介)
2. [项目结构](#项目结构)
3. [核心组件](#核心组件)
4. [架构总览](#架构总览)
5. [详细组件分析](#详细组件分析)
6. [依赖关系分析](#依赖关系分析)
7. [性能考量](#性能考量)
8. [故障排查指南](#故障排查指南)
9. [结论](#结论)
10. [附录](#附录)

## 简介
本文件面向“同步API”的完整使用与运维文档，聚焦于 scripts/sync-docs.sh 的使用方法与工作机制，涵盖：
- crontab 配置建议与执行频率
- 增量更新机制与 SHA256 对比原理
- 同步流程：从官网拉取最新文档到 raw/ 目录，构建不可变的原始文档镜像
- 配置参数、环境变量、错误处理与监控指标
- 部署与维护指南

## 项目结构
该项目采用“不可变原始镜像 + LLM 编译知识”的双层结构：
- raw/{product}/：不可变的原始文档镜像，由同步脚本从官网抓取并维护
- wiki/{product}/：由 LLM 按照 SCHEMA.md 规则编译生成的结构化知识库
- SCHEMA.md：定义目录结构、页面格式、证据等级、回写规则等

```mermaid
graph TB
subgraph "同步层"
SYNC["scripts/sync-docs.sh"]
end
subgraph "编译层"
INGEST["scripts/ingest.sh"]
SCHEMA["SCHEMA.md"]
end
subgraph "数据层"
RAW_CA["raw/cloud-agents/"]
RAW_QW["raw/qoderwake/"]
WIKI["wiki/"]
LOG["wiki/log.md"]
end
SYNC --> RAW_CA
SYNC --> RAW_QW
SYNC --> INGEST
INGEST --> WIKI
INGEST --> LOG
SCHEMA -. 规则约束 .-> INGEST
```

图表来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)

章节来源
- [SCHEMA.md:7-102](file://SCHEMA.md#L7-L102)

## 核心组件
- 同步脚本：scripts/sync-docs.sh
  - 从官网 https://docs.qoder.com 拉取指定文档，写入 raw/cloud-agents 与 raw/qoderwake
  - 通过 SHA256 对比实现增量更新
  - 若检测到更新，自动触发 scripts/ingest.sh
- 编译脚本：scripts/ingest.sh
  - 增量/全量/Lint 模式，依据 SCHEMA.md 规则更新 wiki/
  - 通过 qodercli 执行编译，写入 wiki/log.md
- 规则文件：SCHEMA.md
  - 定义 wiki 目录结构、页面格式、证据等级、回写规则
- 示例原始文档：raw/cloud-agents/overview.md、raw/qoderwake/overview.md
- 日志：wiki/log.md

章节来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)
- [raw/cloud-agents/overview.md:1-84](file://raw/cloud-agents/overview.md#L1-L84)
- [raw/qoderwake/overview.md:1-42](file://raw/qoderwake/overview.md#L1-L42)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)

## 架构总览
同步API的端到端流程如下：
- 每晚定时执行 sync-docs.sh
- 从官网抓取目标文档，下载到临时目录，计算 SHA256
- 与本地 raw/ 文件比较，若不同则覆盖写入
- 若有更新，触发 ingest.sh，将变化编译到 wiki/，并追加日志

```mermaid
sequenceDiagram
participant Cron as "Crontab"
participant Sync as "sync-docs.sh"
participant Remote as "docs.qoder.com"
participant Raw as "raw/{product}/"
participant Ingest as "ingest.sh"
participant Wiki as "wiki/"
participant Log as "wiki/log.md"
Cron->>Sync : "定时触发"
Sync->>Remote : "HTTP GET 文档"
Remote-->>Sync : "返回内容"
Sync->>Sync : "计算 SHA256 并对比"
alt "内容有更新"
Sync->>Raw : "写入新内容"
Sync->>Ingest : "检测到更新，触发编译"
Ingest->>Wiki : "按规则编译"
Ingest->>Log : "追加操作记录"
else "无更新"
Sync-->>Cron : "结束"
end
```

图表来源
- [scripts/sync-docs.sh:76-151](file://scripts/sync-docs.sh#L76-L151)
- [scripts/ingest.sh:60-81](file://scripts/ingest.sh#L60-L81)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)

## 详细组件分析

### 同步脚本：scripts/sync-docs.sh
- 功能概述
  - 从官网 https://docs.qoder.com 拉取 Cloud Agents 与 QoderWake 的指定文档
  - 将内容写入 raw/cloud-agents 与 raw/qoderwake
  - 通过 SHA256 对比实现增量更新
  - 若有更新，自动触发 ingest.sh
- 关键流程
  - 初始化：确定脚本根目录、临时目录、计数器
  - 产品配置：定义各产品的目标目录与文档映射
  - 循环同步：遍历文档映射，下载远程内容，对比本地 SHA256，必要时覆盖
  - 结束：统计更新数量，触发编译
- 增量更新机制与 SHA256 对比原理
  - 下载到临时文件，计算本地与远程的 SHA256
  - 若不同则覆盖写入，计数器加一
  - 该机制确保只在内容真正变化时才写入，减少不必要的编译
- 错误处理
  - curl 失败时打印警告并跳过该文档
  - 退出前清理临时目录
- 监控指标
  - 更新文件数：用于判断是否触发编译
  - 时间戳：记录开始与结束时间，便于日志审计
- 配置参数与环境变量
  - 无显式环境变量依赖
  - 通过脚本内常量配置产品与文档映射
- 部署与维护
  - 建议每晚 22:00 执行
  - 输出日志重定向至文件，便于监控

章节来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)

### 编译脚本：scripts/ingest.sh
- 功能概述
  - 增量/全量/Lint 三种模式
  - 依据 SCHEMA.md 规则，将 raw/ 变化编译到 wiki/
  - 通过 qodercli 执行编译，写入 wiki/log.md
- 增量检测
  - 基于 wiki/log.md 的时间戳，查找自上次编译以来更新的 raw 文件
  - 若无变化则跳过
- 全量与 Lint
  - 全量模式：读取 raw/ 下所有文件，按规则生成 wiki/
  - Lint 模式：对 wiki/ 执行健康检查，输出问题清单
- 规则约束
  - 严格遵循 SCHEMA.md 的页面格式、证据等级、交叉引用规则
  - 更新 index.md 与 log.md

章节来源
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [SCHEMA.md:142-206](file://SCHEMA.md#L142-L206)

### 规则文件：SCHEMA.md
- 目录结构
  - wiki/ 顶层与各产品命名空间的 entities/concepts/guides/comparisons 分类
- 页面格式
  - 标题、概述、详细内容、交叉引用、来源（含证据等级）
- 回写规则
  - Query 回答后，满足条件即回写 wiki/，并更新 index.md 与 log.md
- Lint 检查项
  - 矛盾、过时、孤立页、缺页、交叉引用完整性

章节来源
- [SCHEMA.md:1-252](file://SCHEMA.md#L1-L252)

### 示例原始文档
- raw/cloud-agents/overview.md：展示 Cloud Agents 的概览、工作流程、认证方式、分页机制等
- raw/qoderwake/overview.md：展示 QoderWake 的概览、角色体系、快速使用等

章节来源
- [raw/cloud-agents/overview.md:1-84](file://raw/cloud-agents/overview.md#L1-L84)
- [raw/qoderwake/overview.md:1-42](file://raw/qoderwake/overview.md#L1-L42)

### 日志：wiki/log.md
- 记录每次编译操作的时间线、来源、影响范围与修复情况
- 作为 ingest.sh 增量检测的重要依据

章节来源
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)

## 依赖关系分析
- 同步脚本依赖
  - curl：用于下载官网文档
  - shasum：用于计算 SHA256
  - bash：脚本运行环境
- 编译脚本依赖
  - qodercli：执行编译与回写
  - SCHEMA.md：规则约束
- 间接依赖
  - wiki/log.md：作为增量检测的时间锚点

```mermaid
graph LR
SYNC["sync-docs.sh"] --> CURL["curl"]
SYNC --> SHASUM["shasum"]
SYNC --> RAW["raw/"]
SYNC --> INGEST["ingest.sh"]
INGEST --> QODERCLI["qodercli"]
INGEST --> SCHEMA["SCHEMA.md"]
INGEST --> LOG["wiki/log.md"]
INGEST --> WIKI["wiki/"]
```

图表来源
- [scripts/sync-docs.sh:89-150](file://scripts/sync-docs.sh#L89-L150)
- [scripts/ingest.sh:88-89](file://scripts/ingest.sh#L88-L89)
- [SCHEMA.md:142-206](file://SCHEMA.md#L142-L206)
- [wiki/log.md:1-96](file://wiki/log.md#L1-L96)

章节来源
- [scripts/sync-docs.sh:1-165](file://scripts/sync-docs.sh#L1-L165)
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)

## 性能考量
- 增量更新
  - 通过 SHA256 对比，避免重复写入，降低编译压力
- 并发与资源
  - 同步阶段仅进行 HTTP 下载与本地 IO，资源占用较低
  - 编译阶段由 qodercli 执行，受其资源消耗影响
- 网络与可靠性
  - 建议在稳定的网络环境下执行，避免频繁失败导致跳过
- 日志与审计
  - 建议开启日志重定向，保留足够历史以便回溯

## 故障排查指南
- 同步脚本常见问题
  - curl 失败：检查网络连通性与官网可达性，查看日志中的警告信息
  - 无更新但预期触发编译：确认 SHA256 对比逻辑是否生效，检查临时目录清理是否正常
  - 未触发编译：确认 UPDATED 计数是否大于 0
- 编译脚本常见问题
  - qodercli 未安装或权限不足：确保已正确安装并具备执行权限
  - 增量检测无效：确认 wiki/log.md 是否存在且时间戳较新
  - 规则不一致：核对 SCHEMA.md 的页面格式与证据等级标注
- 监控与回归
  - 回归测试：使用 scripts/regression.py 与 tests/regression-cases.yaml 验证 wiki 内容覆盖度
  - 报告输出：默认输出到 tests/regression-YYYY-MM-DD.md

章节来源
- [scripts/sync-docs.sh:89-150](file://scripts/sync-docs.sh#L89-L150)
- [scripts/ingest.sh:60-81](file://scripts/ingest.sh#L60-L81)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [tests/regression-cases.yaml:1-209](file://tests/regression-cases.yaml#L1-L209)

## 结论
- scripts/sync-docs.sh 提供可靠的增量同步能力，通过 SHA256 对比确保只在内容变化时触发编译
- scripts/ingest.sh 严格遵循 SCHEMA.md 规则，保证 wiki/ 的一致性与可维护性
- 建议配合 crontab 定时执行与日志监控，形成闭环的自动化知识库维护流程

## 附录

### 使用方法与配置
- crontab 配置建议
  - 每晚 22:00 执行，输出重定向至日志文件
  - 参考脚本注释中的示例
- 增量更新机制
  - 通过 SHA256 对比实现，仅在内容变化时写入 raw/
- SHA256 对比原理
  - 下载到临时文件，分别计算本地与远程的 SHA256，不同则覆盖
- 同步流程
  - 从官网拉取 → 计算对比 → 写入 raw/ → 触发 ingest.sh → 编译 wiki/ → 追加日志

章节来源
- [scripts/sync-docs.sh:5-7](file://scripts/sync-docs.sh#L5-L7)
- [scripts/sync-docs.sh:103-113](file://scripts/sync-docs.sh#L103-L113)
- [scripts/sync-docs.sh:159-164](file://scripts/sync-docs.sh#L159-L164)

### 配置参数与环境变量
- 无显式环境变量依赖
- 产品与文档映射在脚本内定义，便于维护与扩展

章节来源
- [scripts/sync-docs.sh:18-51](file://scripts/sync-docs.sh#L18-L51)

### 错误处理与监控指标
- 错误处理
  - curl 失败时跳过该文档并继续
  - 退出前清理临时目录
- 监控指标
  - 更新文件数：用于判断是否触发编译
  - 时间戳：开始/结束时间，便于审计

章节来源
- [scripts/sync-docs.sh:89-113](file://scripts/sync-docs.sh#L89-L113)
- [scripts/sync-docs.sh:153-157](file://scripts/sync-docs.sh#L153-L157)

### 部署与维护指南
- 部署
  - 安装依赖：curl、shasum、bash
  - 安装 qodercli（编译阶段使用）
  - 设置 crontab 定时任务
- 维护
  - 定期执行 Lint 模式，检查 wiki/ 健康状况
  - 使用回归测试脚本评估内容覆盖度
  - 核对 SCHEMA.md 的规则一致性

章节来源
- [scripts/ingest.sh:1-93](file://scripts/ingest.sh#L1-L93)
- [scripts/regression.py:1-192](file://scripts/regression.py#L1-L192)
- [SCHEMA.md:196-206](file://SCHEMA.md#L196-L206)