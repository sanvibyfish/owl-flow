跨 session 交接：上下文太长开始失真，开新 session 接棒。

主 Lead 同步完成，不 spawn subagent（几十秒的事，不要异步）。

1. `.kickoff/*/`（排除 `_archive/`）里有近 7 天改动过文件的目录 → 不写 HANDOFF.md，回一句「/kickoff `{slug}` 在跑，phase 文件就是天然交接包。直接 /clear，新会话启动时会自动提示接着跑」，结束。更早的未归档目录视为搁置，不拦
2. 写 `docs/HANDOFF.md`（覆盖）：
   ```markdown
   # Handoff - YYYY-MM-DD HH:MM

   {目标：在做什么、为什么}。{进展：到哪了，有具体 file:line 就带上}。下一步：{接棒人该立刻做什么}。
   ```
3. 屏幕输出：
   ```
   📦 交接包已写：docs/HANDOFF.md
   🔄 直接 /clear 或开新会话，启动时会自动读到
   ```

**就一段话三句，像 auto recap。** 不写 Mission / 进度快照 / 关键决策 / 失败尝试 / 陷阱 / 打开的问题这些板块——太重，90% 场景用不上。已完成细节 git log 里有。标准是接棒人 30 秒读懂目标 + 下一步。

范例：
> 目标是给笔记 App 的收藏侧栏加「按收藏时间倒序」，用户要求和置顶栏的排序口径一致。接口已改完（`server/routes/favorites.ts:42` 按 `createdAt desc`），网页侧栏还在读旧字段 `web/components/Sidebar.tsx:88`。下一步：改网页侧栏读新字段，然后在浏览器里收藏三条笔记核对顺序。

接棒任务完成时，主动删除 `docs/HANDOFF.md`，避免新会话误接旧交接包。新会话怎么读到它：SessionStart hook `~/.claude/hooks/session-handoff.sh` 在 startup / clear 时把文件内容放进上下文（注册方法见本仓库 `templates/settings.hook.json`）。用户确认接棒后由新会话的 Claude 删除；用户说先做别的就保留。

$ARGUMENTS
