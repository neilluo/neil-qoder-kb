#!/bin/bash
# =============================================================================
# Qoder Cloud Agent 知识库自动同步脚本
# 
# 功能：从官网 https://docs.qoder.com 拉取 Cloud Agents 文档并更新本地知识库
# 建议配置 crontab 每晚 22:00 执行：
#   0 22 * * * /path/to/sync-docs.sh >> /path/to/sync-docs.log 2>&1
# =============================================================================

set -euo pipefail

# 配置
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REFERENCES_DIR="$(cd "$SCRIPT_DIR/../raw" && pwd)"
BASE_URL="https://docs.qoder.com/zh/cloud-agents"
TEMP_DIR=$(mktemp -d)
UPDATED=0

# 需要同步的文档页面映射：本地文件名 -> 远程路径
declare -A DOCS=(
  ["overview.md"]="overview"
  ["quickstart.md"]="quickstart"
  ["define-agent.md"]="define-agent"
  ["environments.md"]="environments"
  ["sessions.md"]="sessions"
  ["tools.md"]="tools"
  ["events-stream.md"]="events-stream"
  ["skills.md"]="skills"
  ["memory-stores.md"]="memory-stores"
  ["managed-agents.md"]="managed-agents"
  ["permission-policies.md"]="permission-policies"
  ["files.md"]="files"
  ["outcomes.md"]="outcomes"
  ["vaults.md"]="vaults"
  ["container-reference.md"]="container-reference"
)

echo "=========================================="
echo "知识库同步开始: $(date '+%Y-%m-%d %H:%M:%S')"
echo "=========================================="

# 清理函数
cleanup() {
  rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

# 对每个文档执行检查和更新
for local_file in "${!DOCS[@]}"; do
  remote_path="${DOCS[$local_file]}"
  remote_url="${BASE_URL}/${remote_path}"
  local_path="${REFERENCES_DIR}/${local_file}"
  temp_file="${TEMP_DIR}/${local_file}"

  echo ""
  echo "检查: ${local_file} (${remote_url})"

  # 下载远程内容
  if ! curl -sL --fail "${remote_url}" -o "$temp_file" 2>/dev/null; then
    echo "  ⚠️  下载失败，跳过: ${remote_url}"
    continue
  fi

  # 如果本地文件不存在，直接写入
  if [ ! -f "$local_path" ]; then
    echo "  🆕 新文件，直接写入"
    cp "$temp_file" "$local_path"
    UPDATED=$((UPDATED + 1))
    continue
  fi

  # 计算 SHA256 对比
  local_sha=$(shasum -a 256 "$local_path" | cut -d' ' -f1)
  remote_sha=$(shasum -a 256 "$temp_file" | cut -d' ' -f1)

  if [ "$local_sha" != "$remote_sha" ]; then
    echo "  🔄 内容有更新，正在同步..."
    cp "$temp_file" "$local_path"
    UPDATED=$((UPDATED + 1))
  else
    echo "  ✅ 无变化"
  fi
done

echo ""
echo "=========================================="
echo "同步完成: $(date '+%Y-%m-%d %H:%M:%S')"
echo "更新文件数: ${UPDATED}"
echo "=========================================="

# 如果有更新，自动触发 ingest
if [ $UPDATED -gt 0 ]; then
  echo ""
  echo "检测到 ${UPDATED} 个文件更新，触发 ingest..."
  "$SCRIPT_DIR/ingest.sh"
fi
