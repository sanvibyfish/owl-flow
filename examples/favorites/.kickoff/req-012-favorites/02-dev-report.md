# 02-dev-report：REQ-012 笔记收藏

> 状态：✅ 完成（第 2 次，QA 打回后修复） | 时间：2026-01-15 | 模式：team | 分支：feat/favorites，`1a2b3c4..4e1a9c2`
> 虚构示例。

## TL;DR

T1–T3 全部完成，单测 38/38、E2E 11/11。独立验收 agent 补出 1 处遗漏（手机端空状态）。QA 打回「连点重复收藏」后加了唯一约束和请求中禁用按钮，提交 `4e1a9c2`。

## 详细产出

### T# 实现摘要

| T# | 状态 | 执行者 | 关键改动 | 测试结果 |
|---|---|---|---|---|
| T1 | ✅ | 低成本模型（pi，单进程） | `favorites` 表 + 三个接口 + 上限 + 归属校验 + api-client | 单测 24/24 |
| T2 | ✅ | 强推理模型 | 星标按钮、侧栏「收藏」分组、空状态、失败回滚 | 单测 8/8，E2E 6/6 |
| T3 | ✅ | 中档模型 | 同 T2 的手机端；验收后补空状态 | 单测 6/6，E2E 5/5 |

独立验收（中档模型，逐条对照 R# / AC#）：T1、T2 无遗漏；T3 漏了 R6（抽屉里没有收藏时整个分组不渲染，而不是显示空状态）→ T3 执行者补上 → 复验通过。

smell-scan（T1）：命中 1 处 `const ids = body.noteIds ?? []`，该字段契约里是必填，已删除兜底。新增 212 行，预计 200 行。

### 复用与兄弟位置清单

| T# | 找到的已有实现 / 复用点 | 兄弟位置（修 bug 时） |
|---|---|---|
| T1 | 复用 `assertNoteVisible` `server/db/notes.ts:31`；照 `server/routes/notes/pin.ts:14` 写路由；`request()` `packages/api-client/request.ts:8` | 修连点重复时搜了「先查后插」写法：`server/db/pins.ts:22` 置顶有同样问题 → 已有唯一约束，无需改 |
| T2 | 复用侧栏分组 `web/components/Sidebar.tsx:60`、`useOptimisticToggle` `packages/shared/useOptimisticToggle.ts:9` | 无 |
| T3 | 复用 `DrawerSection` `mobile/components/DrawerSection.tsx:18`、`useOptimisticToggle` | 无 |

### 文件变更

| 文件 | 改动 |
|---|---|
| `db/migrations/0012_favorites.sql:1-18` | 新表 `favorites(user_id, note_id, created_at)`；修复后加 `UNIQUE (user_id, note_id)` |
| `server/db/favorites.ts:1-64` | `addFavorite`（`INSERT … ON CONFLICT DO NOTHING`，同事务内计数判上限）、`removeFavorite`、`listFavorites` |
| `server/routes/notes/favorite.ts:1-41` | POST / DELETE，可见性校验，409 文案取 `server/errors/messages.ts` |
| `server/routes/favorites.ts:1-22` | GET 列表，`createdAt desc`，`no-store` |
| `packages/api-client/favorites.ts:1-30` | `favoriteNote` / `unfavoriteNote` / `listFavorites` |
| `web/components/note/FavoriteButton.tsx:1-48` | 星标按钮；修复后 in-flight 时 `disabled` |
| `web/components/Sidebar.tsx:60-92` | 新增「收藏」分组 + 空状态 |
| `web/pages/NoteDetail.tsx:40-44` | 挂按钮 |
| `mobile/components/FavoriteButton.tsx:1-52` | 同网页；修复后 in-flight 时禁用 |
| `mobile/screens/NoteDetail.tsx:96-101` | 挂按钮 |
| `mobile/navigation/Drawer.tsx:30-71` | 抽屉「收藏」分组 + 空状态 |

### 测试结果

`<单元测试命令>` → 38 passed；`<web E2E 命令> favorites` → 6 passed；`<mobile E2E 命令> favorites.yaml` → 5 passed。均在 `4e1a9c2` 上全量重跑。

### 偏离方案

无。上限判断从「先 count 再 insert」改成同事务内完成（防并发越过上限），契约不变。

### 反馈历史

| 时间 | 来源 | 内容 | 处理 |
|---|---|---|---|
| 2026-01-15 11:10 | QA 打回（03-qa-report 失败项 F1） | 网页快速连点星标，侧栏出现两条相同笔记，库里两行 | T1：迁移加唯一约束 + `ON CONFLICT DO NOTHING`；T2 / T3：请求中禁用按钮。提交 `4e1a9c2` |

## 给下一棒的输入

- 验收账号：项目 CLAUDE.md 指定的 `.env.local` 里的 `TEST_EMAIL` / `TEST_PASSWORD`；AC9 用专用账号 `TEST_LIMIT_EMAIL`（脚本 `scripts/seed-favorites.ts` 造 500 条）
- 薄弱点：上限判断在并发下的表现（同事务计数，但未压测）；手机抽屉空状态是补的，样式只对过画板 5
- 已知偏离：无，按方案验收
- 文件变更范围：见上表；QA 修复后只需重跑 AC1、AC2、AC3 + 连点检查
