#!/bin/sh
# SessionStart（startup / clear）：把 /handoff 交接包和近 7 天在跑的 /kickoff 交给新会话。
# stdout 会进新会话的上下文。
cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0

if [ -f docs/HANDOFF.md ]; then
  echo "【交接包】docs/HANDOFF.md 存在（上一会话用 /handoff 留下）。第一次回复先转述其中的目标、进展、下一步，问用户是否接着做；用户确认接棒就删掉这个文件，说先做别的就保留。内容："
  cat docs/HANDOFF.md
fi

if [ -d .kickoff ]; then
  active=$(find .kickoff -mindepth 2 -maxdepth 2 -type f -mtime -7 ! -path '.kickoff/_archive/*' 2>/dev/null | cut -d/ -f2 | sort -u | tr '\n' ' ')
  if [ -n "$active" ]; then
    echo "【进行中的 /kickoff】这些未归档目录近 7 天有改动：${active}。第一次回复时按已有的 0N 文件说明上次跑到哪个 Phase（摘 TL;DR 一句），问用户是否接着跑。"
  fi
fi
exit 0
