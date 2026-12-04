# 04-review：REQ-012 笔记收藏

> 状态：✅ 完成 | 时间：2026-01-16 | 审查范围：`1a2b3c4..4e1a9c2`（11 个文件，+486 / −3）；修复提交 `9b7d0e5`
> 虚构示例。

## TL;DR

七路评审共 9 条发现（去重后 8 个问题）：1 条两路共识（删笔记不删收藏，P2 → 升 P1）已修，另修 3 条单路 P2、1 条 P3（/simplify 自动修）；1 条按逃生口拒修，2 条 P3 交用户。修复影响的 AC3、AC5 已定向复验通过。可以归档、开 PR。

## 详细产出

### 各路结果

| 阵营 | 路 | 发现 | 修了 | 状态 |
|---|---|---|---|---|
| A | 外部审查 1（Codex CLI） | 2 | 2 | ✅ |
| A | 外部审查 2（pi CLI） | 1 | 1 | ✅ |
| A | 外部审查 3（agy） | 1 | 0（拒修） | ✅（跑后 `git status` 与起跑前一致，无越权写入） |
| B | code-reviewer | 2 | 1 | ✅ |
| B | silent-failure-hunter | 1 | 1 | ✅ |
| B | code-simplifier | 1 | 0（P3） | ✅ |
| B | /simplify（本阶段允许自动修） | 1 | 1 | ✅ |

### 共识问题

**C1 删除笔记后收藏残留**（外部审查 1：minor；code-reviewer：minor → 两路共识，P2 升 **P1**）

- 位置：`db/migrations/0012_favorites.sql:6`（`note_id` 无外键）；`server/routes/favorites.ts:14` 直接返回残留行
- 后果：删掉的笔记仍出现在收藏栏，点进去 404；残留行还占着 500 条上限
- 核实事实前提：本地删除一条已收藏笔记 → `GET /api/favorites` 仍返回它（与 QA 薄弱点一致），成立
- 修复：迁移尚未上线，直接在 `0012` 里加 `REFERENCES notes(id) ON DELETE CASCADE`；补真实库测试「删笔记 → 收藏行消失」

### 修复清单

| 问题 | 严重度 | 发现者 | 处理 | 位置 | 受影响 AC# 复验 |
|---|---|---|---|---|---|
| C1 删笔记后收藏残留 | P1（共识升档） | 外部审查 1 + code-reviewer | 已修 | `9b7d0e5` `db/migrations/0012_favorites.sql:6` | AC3 ✅、AC5 ✅（删掉全部收藏的笔记后显示空状态） |
| 收藏后刷新列表失败只 `console.error` | P2 | silent-failure-hunter | 已修：提示「列表刷新失败」并保留旧列表 | `9b7d0e5` `web/components/note/FavoriteButton.tsx:31` | AC6 ✅ |
| 404 / 409 错误响应缺 `Cache-Control: private, no-store` | P2 | 外部审查 2 | 已修 | `9b7d0e5` `server/routes/notes/favorite.ts:12` | AC7 ✅、AC9 ✅ |
| 上限计数与插入不在同一语句，极端并发可多 1 条 | P2 | 外部审查 1 | 已修：插入改为带计数条件的单语句 | `9b7d0e5` `server/db/favorites.ts:18` | AC9 ✅ |
| 多余 import | P3 | /simplify | 已自动修 | `9b7d0e5` `mobile/screens/NoteDetail.tsx:3` | — |

### 拒修清单

| 问题 | 严重度 | 发现者 | 拒修理由（逃生口） |
|---|---|---|---|
| `listFavorites` 失败时返回本地缓存兜底 | P2 | 外部审查 3 | 逃生口 1：与已登记的设计冲突（全局「默认不写 fallback」，REQ-012 决策 5 不做离线），失败应显式提示 |

### 交用户决定（P3）

| 问题 | 发现者 | 建议 |
|---|---|---|
| `FavoriteButton` 与 `PinButton` 结构相似，建议抽公共组件 | code-simplifier | 仅 2 处调用，不满足「3 处才抽」，默认不动 |
| `listFavorites` 建议改名 `getFavorites` | code-reviewer | 与现有 `listPins` 命名一致，默认不动 |

### Doc Engineer 变更

| 文件 | 改了什么 | 依据 |
|---|---|---|
| `docs/features/012-favorites.md` | 新建 FEAT-012（功能概述、接口、上限、级联删除） | 02 文件变更清单 |
| `docs/features/007-pin.md` | 「侧栏」一节加「收藏」组 | 03 文档偏离 |
| `docs/features/README.md`、`docs/requirements/README.md` | 索引加 FEAT-012；REQ-012 状态 🟡 | docs-standards |

### 规则沉淀提议（等用户同意）

- 命中记录：规则 1（刷新失败只打 console）、规则 11（错误响应缺 no-store）、规则 2（上限计数与插入非原子）。
- 新问题类型「删父记录时子表残留」：第 1 次出现，提议放进「观察中」，再出现一次再升规则。

### 反馈历史

无。

## 给下一棒的输入

- 能否归档：能。目标 `.kickoff/_archive/req-012-favorites-20260116/`
- PR 描述草稿：见 `examples/favorites/pr-description.md`（含部署窗口一段）
- 建议下一步：等用户说「推上去，开 PR」；合并后部署测试环境，补验 AC8 旧版 App 部分
- 需要用户决策：上面 2 条 P3；规则沉淀提议
