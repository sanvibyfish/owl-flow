<!-- 虚构示例。标题：feat: 笔记收藏（网页 + 手机） -->

## 做了什么

REQ-012：笔记详情页加星标，网页和手机都能收藏 / 取消；侧栏新增「收藏」栏，按收藏时间倒序。单用户上限 500 条。写法照「置顶」功能，复用了路由归属校验、乐观切换 hook 和侧栏分组组件。

- 服务端：`favorites` 表（`UNIQUE (user_id, note_id)`、删笔记级联删除）；`POST` / `DELETE /api/notes/:id/favorite`（幂等）、`GET /api/favorites`
- 网页：`FavoriteButton`、侧栏「收藏」分组、空状态
- 手机：同上，抽屉里的「收藏」分组

需求正文：<ARTIFACT_URL_ARCHITECTURE>（摘要 `docs/requirements/012-favorites.md`）

## 部署窗口

- 上线顺序：先执行迁移 `0012_favorites`（只新增 `favorites` 表），再发新代码；新代码不会遇到缺表
- 旧代码 × 新数据：迁移后、新代码上线前，旧代码不读 `favorites` 表，无影响
- 新代码 × 旧数据：迁移已执行，老用户没有收藏记录，侧栏显示空状态
- 迁移失败或未执行时：不发新代码（新代码依赖这张表，缺表会让收藏接口 500）
- 旧版 App：不显示收藏入口；接口是新增的，不影响旧接口
- 需要手动清的缓存：无（新接口全部 `Cache-Control: private, no-store`）

## 测试

- 单测 39/39、E2E 11/11（`9b7d0e5` 上全量重跑）；迁移真实库测试覆盖「该改 / 不该改 / 跑第二次 / 删笔记级联」
- QA 实操：网页 + iOS 模拟器逐条走 AC1–AC9，截图在 `.kickoff/_archive/req-012-favorites-20260116/screenshots/`
- 未验证：旧版 App 打开笔记（本地无旧版安装包），合并后在测试环境补验

## 评审

七路 cross-review，P0–P2 已全部修复，修复后定向复验 AC3、AC5、AC6、AC7、AC9。拒修 1 条：「列表失败时返回本地缓存兜底」——与已登记的设计冲突（不写 fallback、不做离线），失败显式提示。P3 两条未改（2 处调用不抽组件；命名与 `listPins` 保持一致）。

🤖 Generated with [Claude Code](https://claude.com/claude-code)
