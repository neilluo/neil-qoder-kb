#!/bin/bash
# =============================================================================
# Qoder Products 知识库自动同步脚本 (v2 — llms.txt 驱动)
#
# v2 变更（2026-08-15）：
#   - 改用官网 llms.txt 标准索引自动发现页面，不再硬编码文档清单
#   - 改用每页 `.md` 后缀直出 Markdown（旧版抓 HTML，847KB → 4KB，信噪比大幅提升）
#   - 覆盖全部产品命名空间（旧版仅 cloud-agents + qoderwake）
#   - 并行抓取（8 并发）+ MANIFEST.tsv 记录 local_path/source_url/sha256/fetched_at
#   - 生成 .sync-report.md 差异报告供 LLM Ingest 消费
#
# 用法：
#   ./sync-docs.sh              # 同步 + 有变化则触发 ingest
#   ./sync-docs.sh --no-ingest  # 仅同步并出报告，不触发 ingest
#   ./sync-docs.sh --dry-run    # 只报告将要抓取的页面，不写盘
# =============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KB_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
RAW_DIR="${KB_ROOT}/raw"
MANIFEST="${RAW_DIR}/MANIFEST.tsv"
REPORT="${KB_ROOT}/.sync-report.md"
WORK_DIR="$(mktemp -d)"
BASE="https://docs.qoder.com"
LANG_PREFIX="zh"
PARALLEL=8

NO_INGEST=0
DRY_RUN=0
for arg in "$@"; do
  case "$arg" in
    --no-ingest) NO_INGEST=1 ;;
    --dry-run)   DRY_RUN=1 ;;
  esac
done

cleanup() { rm -rf "$WORK_DIR"; }
trap cleanup EXIT

echo "=========================================="
echo "知识库同步 v2 开始: $(date '+%Y-%m-%d %H:%M:%S')"
echo "=========================================="

# ─────────────────────────────────────────────────────────────
# 1. 发现：从 llms.txt 抽取全部文档路径
# ─────────────────────────────────────────────────────────────
echo ""
echo "── [1/5] 拉取 llms.txt 索引 ──"
if ! curl -sL --compressed --max-time 60 --fail "${BASE}/llms.txt" -o "${WORK_DIR}/llms.txt"; then
  echo "❌ llms.txt 拉取失败，中止" >&2
  exit 1
fi
grep -o "${BASE}/[^)]*\.md" "${WORK_DIR}/llms.txt" \
  | sed "s|${BASE}/||; s|\.md$||" | sort -u > "${WORK_DIR}/discovered.txt"
echo "  发现 $(wc -l < "${WORK_DIR}/discovered.txt" | tr -d ' ') 个页面"

# QoderWork 文档仍存活但已从 llms.txt 索引移除 → 显式补充
# （2026-08-15 逐个探测确认 200 的 22 个页面；awareness 已 404，内容迁至 memory）
cat >> "${WORK_DIR}/discovered.txt" <<'EOF'
qoderwork/introduction
qoderwork/quick-start
qoderwork/install-macos
qoderwork/install-windows
qoderwork/ui-overview
qoderwork/chat-basics
qoderwork/use-cases
qoderwork/user-stories
qoderwork/skills
qoderwork/skill-creation
qoderwork/expert-kits
qoderwork/connectors
qoderwork/mcp-walkthrough
qoderwork/computer-use
qoderwork/app-snapshots
qoderwork/file-management
qoderwork/memory
qoderwork/voice-input
qoderwork/hooks
qoderwork/scheduled-tasks
qoderwork/im-channels
qoderwork/settings
EOF
sort -u "${WORK_DIR}/discovered.txt" -o "${WORK_DIR}/discovered.txt"

# ─────────────────────────────────────────────────────────────
# 2. 路由：远端路径 → 本地 raw 命名空间；并做 curation 过滤
# ─────────────────────────────────────────────────────────────
# API 参考区共约 200 页。策略（全量镜像）：**不再做动词级 curation**。
#
# 两次教训都出在“自以为能预判哪些页无增量信息”上：
#
# 教训一（2026-08-15，白名单式）：只保留 schemas/overview/create/list，
#   误杀了 81 个语义唯一的动作与子资源端点：
#   sessions/stream-events、send-event（SSE 主链路！）、*-thread*（多 Agent 线程）、
#   *-resource*（取代 memory_store_ids 的 resources 机制）、
#   environments/work/{poll,ack,heartbeat,stop,stats}（自托管队列全协议）、
#   files/{upload,download}、memory-stores/*-memory、skills/*-version、
#   vaults/*-credential、forward/channels/*-qr-session与*pair-channel。
#
# 教训二（2026-08-15 实测推翻）：改成黑名单式（跳 get/update/delete/archive）后，
#   曾声称“已逐页核实无一页具唯一语义”——这个结论被真实 API 证伪：
#   · `DELETE /forward/templates/{id}` 实测返 **405**，`POST .../archive` 才是
#     该资源**唯一**的移除路径 → archive 页带唯一语义
#   · vaults / sessions / environments / memory-stores **同时**有 delete 和 archive
#     → 硬删 vs 软删的差异（不可逆性、对依赖的影响）本身就是关键知识
#
# 结论：raw 是**镜像层**，单页仅 ~4KB，全量拉取的成本远低于“判错一页就造成
# 静默知识空白”的代价。**不要再引入任何形式的动词级筛选。**
# 仅 events/（限时活动页）仍跳过：内容注定过期且无知识价值，见 map_path。
should_keep_api() {
  return 0
}

map_path() {
  local p="$1" out
  case "$p" in
    events/*)                     return 1 ;;   # 限时活动页，波动大无知识价值
    cloud-agents/api/*)           should_keep_api "$p" || return 1
                                  out="cloud-agents/api/${p#cloud-agents/api/}" ;;
    cloud-agents/*)               out="cloud-agents/${p#cloud-agents/}" ;;
    cli/sdk/*)                    out="qodercli/sdk/${p#cli/sdk/}" ;;
    cli/*)                        out="qodercli/${p#cli/}" ;;
    qoderwake/*)                  out="qoderwake/${p#qoderwake/}" ;;
    qoderwork/*)                  out="qoderwork/${p#qoderwork/}" ;;
    plugins/*)                    out="qoderplugin/${p#plugins/}" ;;
    mobile/*)                     out="mobile/${p#mobile/}" ;;
    account/*)                    out="account/${p#account/}" ;;
    Credits)                      out="account/credits" ;;
    release-notes/*)              out="release-notes/${p#release-notes/}" ;;
    product-series/*)             out="product-series/${p#product-series/}" ;;
    customer-cases/*)             out="customer-cases/${p#customer-cases/}" ;;
    desktop/*)                    out="qoderdesktop/${p#desktop/}" ;;
    user-guide/*)                 out="qoderdesktop/user-guide/${p#user-guide/}" ;;
    extensions/*)                 out="qoderdesktop/extensions/${p#extensions/}" ;;
    troubleshooting/*)            out="qoderdesktop/troubleshooting/${p#troubleshooting/}" ;;
    quick-start)                  out="qoderdesktop/quick-start" ;;
    qoder-security-guide)         out="product-series/qoder-security-guide" ;;
    *)                            return 1 ;;   # 未识别路径，跳过并在报告中列出
  esac
  # macOS 默认文件系统大小写不敏感：远端存在 cli/Skills 与 cli/skills、account/Billing
  # 这类大写路径，不归一会造成本地文件名与清单不一致（误判为 orphan）→ 统一小写
  printf '%s\n' "$out" | tr '[:upper:]' '[:lower:]'
}

echo ""
echo "── [2/5] 路由与 curation 过滤 ──"
: > "${WORK_DIR}/plan.tsv"
: > "${WORK_DIR}/skipped.txt"
while IFS= read -r remote_path; do
  [ -z "$remote_path" ] && continue
  if local_rel="$(map_path "$remote_path")"; then
    printf '%s\t%s\n' "$remote_path" "${local_rel}.md" >> "${WORK_DIR}/plan.tsv"
  else
    echo "$remote_path" >> "${WORK_DIR}/skipped.txt"
  fi
done < "${WORK_DIR}/discovered.txt"
PLANNED=$(wc -l < "${WORK_DIR}/plan.tsv" | tr -d ' ')
SKIPPED=$(wc -l < "${WORK_DIR}/skipped.txt" | tr -d ' ')
echo "  计划同步 ${PLANNED} 页 / 跳过 ${SKIPPED} 页"

if [ "$DRY_RUN" -eq 1 ]; then
  echo ""
  echo "── DRY RUN：计划清单 ──"
  column -t -s $'\t' "${WORK_DIR}/plan.tsv"
  echo ""
  echo "── 跳过清单 ──"
  cat "${WORK_DIR}/skipped.txt"
  exit 0
fi

# ─────────────────────────────────────────────────────────────
# 3. 并行抓取到暂存区
# ─────────────────────────────────────────────────────────────
echo ""
echo "── [3/5] 并行抓取（${PARALLEL} 并发）──"
mkdir -p "${WORK_DIR}/fetched"
# 文档平台会在每页顶部注入固定的 "Documentation Index" 横幅（3 行引用 + 空行），
# 属样板噪声且每页相同 → 剥离后再入库，避免污染 raw 并干扰 SHA 差异检测。
strip_banner() {
  awk 'NR<=4 && /^> ?(## Documentation Index|Fetch the complete documentation index|Use this file to discover)/ {next}
       NR<=4 && /^$/ && !seen_body {next}
       {seen_body=1; print}' "$1"
}
export -f strip_banner

fetch_one() {
  local remote_path="$1" local_file="$2" retries="${3:-3}"
  local url="${BASE}/${LANG_PREFIX}/${remote_path}.md"
  local out="${WORK_DIR}/fetched/${local_file}"
  local tmp="${out}.dl"
  mkdir -p "$(dirname "$out")"
  local attempt
  for attempt in $(seq 1 "$retries"); do
    if curl -sL --compressed --max-time 45 --fail "$url" -o "$tmp" 2>/dev/null && [ -s "$tmp" ]; then
      strip_banner "$tmp" > "$out"
      rm -f "$tmp"
      printf 'OK\t%s\t%s\t%s\n' "$local_file" "$url" "$(shasum -a 256 "$out" | cut -d' ' -f1)"
      return 0
    fi
    [ "$attempt" -lt "$retries" ] && sleep $((attempt * 2))
  done
  rm -f "$tmp" "$out"
  printf 'FAIL\t%s\t%s\t-\n' "$local_file" "$url"
}
export -f fetch_one
export WORK_DIR BASE LANG_PREFIX

awk -F'\t' '{print $1"|"$2}' "${WORK_DIR}/plan.tsv" \
  | xargs -P "$PARALLEL" -I{} bash -c 'IFS="|" read -r rp lf <<< "$1"; fetch_one "$rp" "$lf"' _ {} \
  > "${WORK_DIR}/fetch-result.tsv"

OK_COUNT=$(grep -c '^OK' "${WORK_DIR}/fetch-result.tsv" || true)
FAIL_COUNT=$(grep -c '^FAIL' "${WORK_DIR}/fetch-result.tsv" || true)
echo "  成功 ${OK_COUNT} / 失败 ${FAIL_COUNT}"

# ───────────────────────────────────────────────────
# 3.5 链接闭包（补 llms.txt 的漏项）
# ───────────────────────────────────────────────────
# llms.txt 并非完全可靠（实测：QoderWork 整个产品的 29 个页面全部缺失）。
# 因此从已抓内容中提取内部链接，递归发现未收录页面，直至闭包。
# 链接两种形式都要管：Markdown `](/path)` 与 MDX 组件 `href="/path"`。
echo ""
echo "── [3.5/5] 链接闭包发现（补 llms.txt 漏项）──"
DISCOVERY_ROUNDS=4
for round in $(seq 1 $DISCOVERY_ROUNDS); do
  grep -rhoE '(href="|\]\()/(zh/)?[A-Za-z0-9][A-Za-z0-9/_-]*' "${WORK_DIR}/fetched" 2>/dev/null \
    | sed -E 's#^(href="|\]\()##; s#^/##; s#^zh/##' \
    | grep -vE '^(images|assets|_next|api-static)/' \
    | grep -vE '\.(png|jpe?g|svg|gif|webp|mp4|zip)$' \
    | sort -u > "${WORK_DIR}/links.txt"

  : > "${WORK_DIR}/new-plan.tsv"
  while IFS= read -r cand; do
    [ -z "$cand" ] && continue
    if local_rel="$(map_path "$cand")"; then
      # 已在计划内则跳过
      grep -qxF "${cand}	${local_rel}.md" "${WORK_DIR}/plan.tsv" && continue
      printf '%s\t%s\n' "$cand" "${local_rel}.md" >> "${WORK_DIR}/new-plan.tsv"
    fi
  done < "${WORK_DIR}/links.txt"
  sort -u "${WORK_DIR}/new-plan.tsv" -o "${WORK_DIR}/new-plan.tsv"

  N_CAND=$(wc -l < "${WORK_DIR}/new-plan.tsv" | tr -d ' ')
  if [ "$N_CAND" -eq 0 ]; then
    echo "  第 ${round} 轮：无新发现，已闭包"
    break
  fi
  echo "  第 ${round} 轮：发现 ${N_CAND} 个候选页，正在验证并抓取…"

  # 发现轮的候选页大量是 404（链接可能指向面包屑或已下线页），只试 1 次不重试
  awk -F'\t' '{print $1"|"$2}' "${WORK_DIR}/new-plan.tsv" \
    | xargs -P "$PARALLEL" -I{} bash -c 'IFS="|" read -r rp lf <<< "$1"; fetch_one "$rp" "$lf" 1' _ {} \
    > "${WORK_DIR}/round-result.tsv"

  R_OK=$(grep -c '^OK' "${WORK_DIR}/round-result.tsv" || true)
  R_FAIL=$(grep -c '^FAIL' "${WORK_DIR}/round-result.tsv" || true)
  echo "    → 新增有效页 ${R_OK} / 无效（404）${R_FAIL}"

  # 只把成功的并入总计划与总结果；失败的不再重试（记入 plan 以避免下轮重复探测）
  cat "${WORK_DIR}/new-plan.tsv" >> "${WORK_DIR}/plan.tsv"
  sort -u "${WORK_DIR}/plan.tsv" -o "${WORK_DIR}/plan.tsv"
  grep '^OK' "${WORK_DIR}/round-result.tsv" >> "${WORK_DIR}/fetch-result.tsv" || true
  [ "$R_OK" -eq 0 ] && { echo "  本轮无有效新页，停止发现"; break; }
done

PLANNED=$(wc -l < "${WORK_DIR}/plan.tsv" | tr -d ' ')
OK_COUNT=$(grep -c '^OK' "${WORK_DIR}/fetch-result.tsv" || true)
echo "  闭包后：计划 ${PLANNED} 页 / 抓取成功 ${OK_COUNT} 页"

# ─────────────────────────────────────────────────────────────
# 4. SHA256 对比 → 落盘 + 分类
# ─────────────────────────────────────────────────────────────
echo ""
echo "── [4/5] SHA256 差异检测与落盘 ──"
: > "${WORK_DIR}/new.txt"; : > "${WORK_DIR}/changed.txt"; : > "${WORK_DIR}/same.txt"
NEW_MANIFEST="${WORK_DIR}/MANIFEST.tsv"
printf 'local_path\tsource_url\tsha256\tfetched_at\n' > "$NEW_MANIFEST"
NOW="$(date '+%Y-%m-%d')"

while IFS=$'\t' read -r status local_file url sha; do
  [ "$status" = "OK" ] || continue
  src="${WORK_DIR}/fetched/${local_file}"
  dst="${RAW_DIR}/${local_file}"
  if [ ! -f "$dst" ]; then
    echo "$local_file" >> "${WORK_DIR}/new.txt"
  else
    old_sha="$(shasum -a 256 "$dst" | cut -d' ' -f1)"
    if [ "$old_sha" = "$sha" ]; then
      echo "$local_file" >> "${WORK_DIR}/same.txt"
    else
      echo "$local_file" >> "${WORK_DIR}/changed.txt"
    fi
  fi
  mkdir -p "$(dirname "$dst")"
  cp "$src" "$dst"
  printf '%s\t%s\t%s\t%s\n' "$local_file" "$url" "$sha" "$NOW" >> "$NEW_MANIFEST"
done < "${WORK_DIR}/fetch-result.tsv"

# 排序时必须把表头单独摘出，否则表头会被排进数据行中间导致后续 NR>1 误删真实条目
{ head -1 "$NEW_MANIFEST"; tail -n +2 "$NEW_MANIFEST" | sort -t$'\t' -k1,1; } > "${NEW_MANIFEST}.sorted"
mv "${NEW_MANIFEST}.sorted" "$NEW_MANIFEST"
cp "$NEW_MANIFEST" "$MANIFEST"

N_NEW=$(wc -l < "${WORK_DIR}/new.txt" | tr -d ' ')
N_CHANGED=$(wc -l < "${WORK_DIR}/changed.txt" | tr -d ' ')
N_SAME=$(wc -l < "${WORK_DIR}/same.txt" | tr -d ' ')
echo "  🆕 新增 ${N_NEW} / 🔄 变更 ${N_CHANGED} / ✅ 无变化 ${N_SAME}"

# 检测源已下线的本地孤儿文件（不自动删除，交由 LLM 判定）
# _archive/ 是已归档的历史快照（源页 404 但 wiki 仍引用其 provenance），不参与 orphan 统计
echo ""
echo "── 源已下线的本地文件（orphan，需人工/LLM 判定）──"
: > "${WORK_DIR}/orphan.txt"
(cd "$RAW_DIR" && find . -name '*.md' -not -path './_archive/*' | sed 's|^\./||' | sort) > "${WORK_DIR}/local-all.txt"
awk -F'\t' '$1 != "local_path"{print $1}' "$NEW_MANIFEST" | sort > "${WORK_DIR}/synced-all.txt"
comm -23 "${WORK_DIR}/local-all.txt" "${WORK_DIR}/synced-all.txt" > "${WORK_DIR}/orphan.txt"
N_ORPHAN=$(wc -l < "${WORK_DIR}/orphan.txt" | tr -d ' ')
echo "  发现 ${N_ORPHAN} 个 orphan"

# ─────────────────────────────────────────────────────────────
# 5. 生成差异报告
# ─────────────────────────────────────────────────────────────
{
  echo "# Sync Report — ${NOW}"
  echo ""
  echo "> 由 scripts/sync-docs.sh v2 生成，供 LLM Ingest 消费。"
  echo ""
  echo "## 摘要"
  echo ""
  echo "| 指标 | 数量 |"
  echo "|------|------|"
  echo "| llms.txt 发现页面 | $(wc -l < "${WORK_DIR}/discovered.txt" | tr -d ' ') |"
  echo "| 计划同步 | ${PLANNED} |"
  echo "| curation 跳过 | ${SKIPPED} |"
  echo "| 抓取成功 | ${OK_COUNT} |"
  echo "| 抓取失败 | ${FAIL_COUNT} |"
  echo "| 🆕 新增 | ${N_NEW} |"
  echo "| 🔄 变更 | ${N_CHANGED} |"
  echo "| ✅ 无变化 | ${N_SAME} |"
  echo "| ⚠️ orphan（源下线） | ${N_ORPHAN} |"
  echo ""
  for section in new changed orphan; do
    case "$section" in
      new)     title="🆕 新增页面" ;;
      changed) title="🔄 内容变更页面" ;;
      orphan)  title="⚠️ Orphan（本地有、远端已无）" ;;
    esac
    echo "## ${title}"
    echo ""
    if [ -s "${WORK_DIR}/${section}.txt" ]; then
      sed 's|^|- |' "${WORK_DIR}/${section}.txt"
    else
      echo "_（无）_"
    fi
    echo ""
  done
  if [ "$FAIL_COUNT" -gt 0 ]; then
    echo "## ❌ 抓取失败"
    echo ""
    grep '^FAIL' "${WORK_DIR}/fetch-result.tsv" | awk -F'\t' '{print "- "$2"  ← "$3}'
    echo ""
  fi
  echo "## curation 跳过清单"
  echo ""
  echo '<details><summary>展开</summary>'
  echo ""
  sed 's|^|- |' "${WORK_DIR}/skipped.txt"
  echo ""
  echo '</details>'
} > "$REPORT"

echo ""
echo "=========================================="
echo "同步完成: $(date '+%Y-%m-%d %H:%M:%S')"
echo "报告: ${REPORT}"
echo "清单: ${MANIFEST}"
echo "=========================================="

if [ $((N_NEW + N_CHANGED)) -gt 0 ] && [ "$NO_INGEST" -eq 0 ]; then
  echo ""
  echo "检测到 $((N_NEW + N_CHANGED)) 个文件新增/变更，触发 ingest..."
  "$SCRIPT_DIR/ingest.sh"
fi
