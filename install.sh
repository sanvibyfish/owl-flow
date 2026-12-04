#!/bin/bash
# 把 claude/ 下的文件复制到 ~/.claude/ 的对应位置，templates/CLAUDE.project.md 复制到 ~/.claude/templates/。
# 默认：目标位置已有同名文件就报错退出，一个文件都不复制。
# --backup：把已有的同名文件改名为 <文件>.bak-owlflow-<时间戳> 再复制（供 agent 安装后合并回用户原有内容）。
# 不改 settings.json，只打印需要加的 hook 配置。装好的文件清单写在 ~/.claude/.owl-flow-manifest，卸载时按它删。
# 用法：./install.sh [--dry-run] [--backup]
set -euo pipefail

DRY_RUN=0
BACKUP=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --backup) BACKUP=1 ;;
    *) echo "用法：./install.sh [--dry-run] [--backup]" >&2; exit 2 ;;
  esac
done
STAMP=$(date +%Y%m%d%H%M%S)

REPO="$(cd "$(dirname "$0")" && pwd)"
DEST="${HOME:?HOME 未设置}/.claude"

# 源文件 → 目标文件，一行一对，用 TAB 分隔
PAIRS=$(
  cd "$REPO/claude"
  find . -type f ! -name '.DS_Store' | sed 's|^\./||' | sort | while read -r f; do
    printf '%s\t%s\n' "$REPO/claude/$f" "$DEST/$f"
  done
  printf '%s\t%s\n' "$REPO/templates/CLAUDE.project.md" "$DEST/templates/CLAUDE.project.md"
)

CONFLICTS=$(printf '%s\n' "$PAIRS" | while IFS=$'\t' read -r _ dst; do
  if [ -e "$dst" ]; then echo "  $dst"; fi
done)
if [ -n "$CONFLICTS" ] && [ "$BACKUP" = 0 ]; then
  echo "以下文件已存在，未做任何改动。加 --backup 会先把它们改名备份再安装：" >&2
  echo "$CONFLICTS" >&2
  exit 1
fi

printf '%s\n' "$PAIRS" | while IFS=$'\t' read -r src dst; do
  if [ "$DRY_RUN" = 1 ]; then
    echo "[dry-run] 复制 ${src#"$REPO"/} → $dst"
  else
    mkdir -p "$(dirname "$dst")"
    if [ -e "$dst" ]; then
      mv "$dst" "$dst.bak-owlflow-$STAMP"
      echo "已备份 $dst → $dst.bak-owlflow-$STAMP"
    fi
    cp "$src" "$dst"
    case "$dst" in *.sh) chmod +x "$dst" ;; esac
    echo "已复制 ${src#"$REPO"/} → $dst"
  fi
done

if [ "$DRY_RUN" = 0 ]; then
  printf '%s\n' "$PAIRS" | cut -f2 > "$DEST/.owl-flow-manifest"
  echo "已写入文件清单 $DEST/.owl-flow-manifest"
fi

cat <<MSG

还差两步（脚本不会替你做）：
1. 把下面这段 hook 配置合并进 $DEST/settings.json 的 "hooks" 字段（已有 SessionStart 就把这一项追加进数组）：
$(cat "$REPO/templates/settings.hook.json")
2. 打开 $DEST/kickoff/roles.md，按你手里的模型和 CLI 改「模型与工具配置」表。
MSG
