该仓库采用基于 **LLM Agent 协同**的自动化知识编译流水线，而非传统的代码构建系统。其核心逻辑围绕“三层架构”（Raw/Wiki/Schema）展开，通过 Shell 脚本和 Python 工具实现文档的自动同步、增量编译与健康检查。

### 1. 核心系统与流程
*   **文档同步 (Sync)**：`scripts/sync-docs.sh` 负责从官方文档站点（docs.qoder.com）拉取 Cloud Agents 和 QoderWake 的最新 Markdown 文件至 `raw/` 目录。它通过 SHA256 校验对比本地与远程内容，仅在检测到变更时触发后续流程。
*   **知识编译 (Ingest)**：`scripts/ingest.sh` 是流水线的核心，调用 `qodercli` 执行 LLM 任务。它读取 `raw/` 中的变更，依据 `SCHEMA.md` 定义的规则，将非结构化的原始文档“编译”为结构化的 Wiki 知识（存入 `wiki/`），并自动维护交叉引用（[[wikilink]]）和索引。
*   **回归测试 (Regression)**：`scripts/regression.py` 提供自动化质量门禁。它基于 `tests/regression-cases.yaml` 中定义的关键词矩阵，对 `wiki/` 语料进行子串匹配测试，确保核心概念（如 Session, Permission, Waker 等）在编译后的知识库中保持高命中率。

### 2. 关键文件与职责
| 文件 | 职责 |
| :--- | :--- |
| `scripts/sync-docs.sh` | 外部数据源同步器，支持增量更新与自动触发 Ingest |
| `scripts/ingest.sh` | LLM 驱动的知识编译器，支持全量/增量/Lint 模式 |
| `scripts/regression.py` | 基于关键词匹配的自动化回归测试工具 |
| `SCHEMA.md` | 知识库的结构化规范，定义目录布局、页面模板及证据等级 |
| `AGENTS.md` | AI Agent 的操作协议，规定读写权限、并发保护及错误恢复 |
| `tests/regression-cases.yaml` | 回归测试用例集，覆盖多产品线的核心实体与概念 |

### 3. 架构约定与开发规则
*   **不可变源层**：`raw/` 目录被视为只读镜像，严禁手动修改，必须由 `sync-docs.sh` 维护。
*   **写入优先协议**：在执行 Ingest 前，Agent 必须先在 `wiki/inbox.md` 登记状态并在 `wiki/log.md` 追加记录，以确保操作的可追溯性。
*   **证据等级标注**：所有 Wiki 页面必须在“来源”段落标注证据等级（如 `[official-docs]`, `[verified-by-api]`）。
*   **自动化触发**：建议在 Crontab 中配置 `sync-docs.sh` 每晚执行，实现知识库的持续集成（CI）。

### 4. 缺失的传统构建组件
*   未发现 `Makefile`、`Dockerfile` 或 `.github/workflows` 等传统 CI/CD 配置文件。
*   项目的“构建”过程完全依赖于本地环境中的 `qodercli` 工具和 Bash/Python 脚本链。