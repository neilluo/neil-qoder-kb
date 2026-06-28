# Wiki 索引

## 实体

- [[agent]] — Agent 配置模板（模型、提示词、工具集、技能）
- [[environment]] — Session 运行的容器环境模板
- [[session]] — 有状态执行实例，绑定 Agent + Environment
- [[event]] — Session 中产生的实时事件流
- [[skill]] — Agent 可关联的领域专业知识模块
- [[memory-store]] — 跨 Session 持久化记忆仓库
- [[vault]] — 安全存储凭据的密钥管理系统
- [[deployment]] — 部署链路与生产注意事项
- [[file]] — 文件上传/挂载/下载

## 概念

- [[occ-versioning]] — 乐观并发控制（版本号防冲突）
- [[session-lifecycle]] — Session 状态机（idle → processing → archived）
- [[sse-event-stream]] — SSE 协议、事件类型与断线重连
- [[permission-model]] — 工具权限策略（allow / ask / deny）
- [[managed-agents-threading]] — 多 Agent 线程模型（Coordinator + Child）
- [[container-sandbox]] — 容器沙箱规格与资源限制

## 指南

- [[quickstart]] — 5 步快速开始
- [[troubleshooting]] — 常见错误诊断与解决
- [[production-checklist]] — 生产环境上线清单

## 对比

- [[tools-vs-skills]] — 工具与技能的区别和选型
- [[memory-vs-files]] — 记忆存储与文件 API 的选型
