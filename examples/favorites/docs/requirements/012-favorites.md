# REQ-012: 笔记收藏（网页 + 手机）

> 虚构示例：给一个笔记 App（网页 + 手机 + 后端）加「收藏」，与 `docs/workflow.html` 的走查一致。
>
> 状态：🟡 In Progress（已合并待上线） | 优先级：P1 | 创建日期：2026-01-12
> 正文：架构 <ARTIFACT_URL_ARCHITECTURE> · 设计稿 <ARTIFACT_URL_DESIGN>
> 备份：`<PRIVATE_BUCKET>/requirements/REQ-012-favorites-architecture.html`、`<PRIVATE_BUCKET>/requirements/REQ-012-favorites-design.html`

## 摘要

用户想把常看的笔记单独放一处。在笔记详情页加星标按钮，网页和手机都能收藏 / 取消；侧栏新增「收藏」栏，按收藏时间倒序列出。服务端新增 `favorites` 表和三个接口，收藏状态以服务端为准、两端一致。单用户上限 500 条。

做法照现有「置顶」功能：路由、归属校验、乐观切换 hook、侧栏分组组件都复用，不另写一套。

不做：收藏夹分组、收藏排序拖拽、分享收藏、离线收藏队列。

## 关键决策

| # | 决策 | 理由 |
|---|---|---|
| 1 | 侧栏按收藏时间倒序（不按笔记更新时间） | 用户审批方案时指定（01-plan 修订 1） |
| 2 | 上限 500 条，超出返回 409 + 服务端文案 | 外部模型查漏时补的边界；无上限会让列表接口无界 |
| 3 | `(user_id, note_id)` 唯一约束，收藏接口幂等 | QA 实操连点出现重复收藏 |
| 4 | 删笔记时级联删收藏（外键 `ON DELETE CASCADE`） | Review 两路共识（P1） |
| 5 | 旧版 App 不加兼容层：新接口是新增的，旧版本看不到入口 | 不影响旧接口，无需按版本分流 |

## 关联

- 代码：`server/routes/notes/favorite.ts`、`server/routes/favorites.ts`、`server/db/favorites.ts`、`db/migrations/0012_favorites.sql`、`packages/api-client/favorites.ts`、`web/components/note/FavoriteButton.tsx`、`web/components/Sidebar.tsx`、`mobile/components/FavoriteButton.tsx`、`mobile/navigation/Drawer.tsx`
- 文档：FEAT-012 `docs/features/012-favorites.md`；复用的置顶功能 FEAT-007
- 过程：`.kickoff/_archive/req-012-favorites-20260116/`（01–04 报告）
- PR：<PR 链接>

## 更新记录

| 日期 | 变更 |
|---|---|
| 2026-01-12 | 创建：架构文档 + 设计稿 |
| 2026-01-13 | 方案审批：侧栏改为按收藏时间倒序；补上限 500 |
| 2026-01-16 | 实现完成：加唯一约束（QA）、删笔记级联删收藏（Review）；PR 已开 |
