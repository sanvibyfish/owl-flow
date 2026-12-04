#!/bin/bash
# 扫低成本模型交回的 diff 里常见的多余写法（规则见 ~/.claude/kickoff/low-cost-model-style.md）。
# 只看新增行；命中不等于一定错，逐条看一眼再决定删不删。
# 用法：smell-scan.sh <base>..<head> [-- <pathspec>...]   （未提交的改动：smell-scan.sh HEAD）
set -euo pipefail

RANGE="${1:?用法：smell-scan.sh <base>..<head> [-- <pathspec>...]}"
shift

# 每个新增行转成「文件<TAB>内容」
LINES=$(git diff --unified=0 "$RANGE" "$@" | awk '
  /^\+\+\+ / { file = substr($0, 7); next }
  /^\+/ { print file "\t" substr($0, 2) }')

FOUND=0
scan() {
  local rule="$1" label="$2" pattern="$3" hits
  hits=$(printf '%s\n' "$LINES" | awk -F'\t' '{ print }' | grep -E $'\t'".*($pattern)" | sed 's/\t/: /; s/^/  /' || true)
  if [ -n "$hits" ]; then
    printf '规则 %s %s\n%s\n' "$rule" "$label" "$hits"
    FOUND=1
  fi
}

scan 1 "空值兜底" '\?\? *(\{\}|\[\]|'"''"'|""|0\b)'
scan 1 "多判 undefined" '[!=]== *undefined'
scan 1 "空 catch" 'catch *(\([^)]*\))? *\{ *\}'
scan 2 "「到不了」的校验" '不应当|到不了|理论上|should never|unreachable'

# 规则 4：同一行注释出现在 3 个及以上文件
DUP=$(printf '%s\n' "$LINES" | awk -F'\t' '
  $2 ~ /^[[:space:]]*(\/\/|#|\*)/ {
    line = $2; sub(/^[[:space:]]*/, "", line)
    if (length(line) > 12 && !((line SUBSEP $1) in pair)) { pair[line SUBSEP $1] = 1; count[line]++ }
  }
  END { for (l in count) if (count[l] >= 3) print "  (" count[l] " 个文件) " l }')
if [ -n "$DUP" ]; then
  printf '规则 4 重复注释\n%s\n' "$DUP"
  FOUND=1
fi

TOTAL=$(printf '%s\n' "$LINES" | grep -c . || true)
echo "新增行数：${TOTAL}（对照任务说明里的预计行数，规则 6）"
if [ "$FOUND" = 0 ]; then echo "没有命中。"; fi
