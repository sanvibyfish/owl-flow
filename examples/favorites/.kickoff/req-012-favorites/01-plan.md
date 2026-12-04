# 01-plan：REQ-012 笔记收藏

> 状态：✅ 已批准（2026-01-13 15:20，第 2 版） | 时间：2026-01-13 | 分支：feat/favorites，起点 `1a2b3c4`
> 架构文档：<ARTIFACT_URL_ARCHITECTURE>（原稿 `.kickoff/req-012-favorites/architecture.html`）· 设计稿：<ARTIFACT_URL_DESIGN>
> 虚构示例。

## TL;DR

10 条需求点（1 条由外部模型查漏补上），拆成 3 个可并行的任务：服务端（低成本模型）、网页（强推理模型）、手机（中档模型）。全部照「置顶」功能的写法复用。用户审批时改了一处：侧栏按收藏时间倒序。

## 详细产出

### 需求审视

原话：「笔记要能收藏，收藏的在侧栏单独一栏，网页和手机都要。」更简单的解法是复用「置顶」——但置顶语义是排在列表最前，收藏是单独一栏、可以很多条，两者不能合并。10 分版本还包括收藏夹分组，本期不做（写进「不做的事」）。

### R# 需求点

| # | 需求点 | 类型 | 涉及层 |
|---|---|---|---|
| R1 | 网页：笔记详情页点星标收藏，再点取消 | 功能 | web、API |
| R2 | 手机：笔记详情页同样可收藏 / 取消 | 功能 | mobile、API |
| R3 | 网页侧栏新增「收藏」栏，列出已收藏笔记，按收藏时间倒序 | 功能（修订 1） | web |
| R4 | 手机侧栏抽屉同样新增「收藏」栏，排序同 R3 | 功能（修订 1） | mobile |
| R5 | 同一账号两端收藏状态一致，以服务端为准 | 功能 | API、web、mobile |
| R6 | 没有收藏时侧栏显示空状态提示 | 边界 | web、mobile |
| R7 | 收藏 / 取消请求失败：星标回到原状态并提示，不出现假成功 | 边界 | web、mobile |
| R8 | 只能收藏自己可见的笔记；收藏列表只返回自己的 | 边界（权限） | API |
| R9 | 新增 `favorites` 表 + 迁移；旧版 App 不受影响 | 隐含 | DB、API |
| R10 | 单用户收藏上限 500 条，超出返回明确提示 | 边界（外部补） | API |

外部模型查漏（外部审查 1，只读）：补了 R10，理由「列表接口无上限，单用户可无限写入」。另报「收藏是否要离线可用」——已问用户，答不做，写进不做的事。

### 复用点

| R# | 已有实现 file:line | 复用方式 |
|---|---|---|
| R1、R2 | 置顶路由 `server/routes/notes/pin.ts:14`；客户端 `packages/api-client/notes.ts:42`（`pinNote`） | 照写法新增路由；api-client 新文件共用 `request()` 封装 `packages/api-client/request.ts:8` |
| R3、R4 | 侧栏分组 `web/components/Sidebar.tsx:60`；抽屉分组 `mobile/components/DrawerSection.tsx:18` | 直接复用分组组件 |
| R7 | 乐观切换 `packages/shared/useOptimisticToggle.ts:9`（置顶在用） | 直接调用 |
| R8 | 可见性校验 `server/db/notes.ts:31`（`assertNoteVisible`） | 直接调用 |
| R5、R6、R9、R10 | 无 | — |

### T# 任务

| # | 任务 | 覆盖需求 | 文件范围 | 依赖 | 模式 | 执行者 |
|---|---|---|---|---|---|---|
| T1 | 服务端：表、迁移、三个接口、上限、归属校验、api-client | R5 R8 R9 R10 | `db/migrations/0012_favorites.sql`、`server/db/favorites.ts`、`server/routes/notes/favorite.ts`、`server/routes/favorites.ts`、`packages/api-client/favorites.ts` | 无 | TDD | 低成本模型 |
| T2 | 网页：星标按钮、侧栏收藏栏、空状态、失败回滚 | R1 R3 R6 R7 | `web/components/note/FavoriteButton.tsx`、`web/components/Sidebar.tsx`、`web/pages/NoteDetail.tsx` | T1 契约 | TDD | 强推理模型（侧栏是共享导航） |
| T3 | 手机：星标按钮、抽屉收藏栏、空状态、失败回滚 | R2 R4 R6 R7 | `mobile/components/FavoriteButton.tsx`、`mobile/screens/NoteDetail.tsx`、`mobile/navigation/Drawer.tsx` | T1 契约 | TDD | 中档模型（照设计稿画板 3–6 + 网页样板） |

三个任务按契约并行；T2 / T3 用 api-client 的类型签名先写，T1 合入后联调。

### 接口契约

| 接口 | 鉴权 | 响应 | 错误 |
|---|---|---|---|
| `POST /api/notes/:id/favorite` | 登录 | `200 { favorited: true, createdAt }`，重复调用幂等 | 404 笔记不可见；409 `FAVORITE_LIMIT`（文案在 `server/errors/messages.ts`） |
| `DELETE /api/notes/:id/favorite` | 登录 | `200 { favorited: false }`，幂等 | 404 笔记不可见 |
| `GET /api/favorites` | 登录 | `200 { items: [{ noteId, title, createdAt }] }`，按 `createdAt desc` | — |

所有响应（含错误）`Cache-Control: private, no-store`。api-client：`favoriteNote(id)`、`unfavoriteNote(id)`、`listFavorites()`，放 `packages/api-client/favorites.ts`。

### 追溯矩阵

| 需求 | 任务 | 验收标准 |
|---|---|---|
| R1 | T2 | AC1 |
| R2 | T3 | AC2 |
| R3、R4 | T2、T3 | AC3 |
| R5 | T1 | AC4 |
| R6 | T2、T3 | AC5 |
| R7 | T2、T3 | AC6 |
| R8 | T1 | AC7 |
| R9 | T1 | AC8 |
| R10 | T1 | AC9 |

### AC# 验收标准（怎么操作 → 应该看到什么）

- **AC1**（R1）网页登录 → 打开一条笔记 → 点星标 → 星标变实心，侧栏「收藏」栏出现这条；再点 → 星标变空心，侧栏里消失。
- **AC2**（R2）手机上同 AC1。
- **AC3**（R3、R4）依次收藏 A、B、C → 两端侧栏顺序都是 C、B、A。
- **AC4**（R5）网页收藏 A → 手机下拉刷新 → A 显示已收藏。
- **AC5**（R6）用没有收藏的账号登录 → 侧栏「收藏」栏显示「还没有收藏的笔记」。
- **AC6**（R7）断网后点星标 → 星标回到原状态，提示「收藏失败，请重试」。
- **AC7**（R8）用账号 B 调 `POST /api/notes/<A 的私有笔记>/favorite` → 404；`GET /api/favorites` 只含 B 自己的。
- **AC8**（R9）迁移在空库和有数据的库各跑两次都成功；旧版 App 打开笔记不报错、没有收藏入口。
- **AC9**（R10）用专用测试账号造 500 条收藏 → 再收藏一条 → 409，界面提示「收藏已达上限（500）」。

测试骨架（Red）：`server/routes/__tests__/favorite.test.ts`（AC4、AC7、AC9）、`db/__tests__/0012_favorites.test.ts`（AC8，真实库）、`web/e2e/favorites.spec.ts`（AC1、AC3、AC5、AC6）、`mobile/e2e/favorites.yaml`（AC2、AC3、AC5）。

### 不做的事

收藏夹分组、拖拽排序、分享收藏、离线收藏队列。

### 修订历史

| 时间 | 用户意见 | 改了什么 |
|---|---|---|
| 2026-01-13 14:50 | 「侧栏按收藏时间倒序。」 | R3、R4 加排序；接口契约 `GET /api/favorites` 加 `createdAt desc`；AC3 新增；重新提交审批 |
| 2026-01-13 15:20 | 「可以。」 | 状态改 ✅ 已批准 |

## 给下一棒的输入

- 项目根目录：`/path/to/notes-app`；项目约定：`/path/to/notes-app/CLAUDE.md`
- 先读：上面的「复用点」「接口契约」两节；关键参考代码 `server/routes/notes/pin.ts:14`、`server/db/pins.ts:8`、`web/components/Sidebar.tsx:60`、`mobile/components/DrawerSection.tsx:18`、`packages/shared/useOptimisticToggle.ts:9`
- 执行者：T1 低成本模型、T2 强推理模型、T3 中档模型（见 T# 表）
- 已知风险：侧栏是共享导航，T2 不得改动其他分组的结构；迁移只新增表，不改 `notes` 表
- 用户反馈历史：见「修订历史」
