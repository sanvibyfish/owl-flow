复盘分析：针对刚刚发生的问题、bug、或踩坑经历，进行结构化复盘。

1. 和用户确认要复盘的主题；`$ARGUMENTS` 为空时先列出 `docs/progress.md` 里的「待复盘」条目让用户挑。复盘写完后删掉对应的那一行
2. spawn subagent 做分析（不占主会话上下文）：时间线、根因（表面 vs 根本）、耗时卡在哪个环节
3. 写入 `docs/postmortem/YYYY-MM-DD-{slug}.md`，章节：问题 / 时间线 / 根因 / 解决方案 / 教训
4. 判断是否外溢：
   - 通用性的坑 → 建议写入 CLAUDE.md（全局或项目）或 Claude Code 的 memory
   - 特定功能 → 更新 `docs/features/` 对应文档的注意事项
   - 评审里反复出现的问题类型 → 建议按 `~/.claude/kickoff/review-learnings.md` 的增删规则提议一条

$ARGUMENTS
