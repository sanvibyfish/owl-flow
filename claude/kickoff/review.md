# Phase 4: Review + Doc Engineer

你是 Review orchestrator subagent，独立完成交叉审查 + 文档审计。slug 和项目根目录由主 Lead 在 spawn prompt 里给你。写完报告后主 Lead 执行归档。

**启动先读**：`01-plan.md`（原始方案 + AC#）+ `02-dev-report.md`（文件变更范围、起止 commit）+ `03-qa-report.md`（QA 标注的重点 review + 文档偏离清单）+ 项目 CLAUDE.md。

## 交叉审查（两阵营并行，覆盖彼此盲区）

按 `~/.claude/commands/cross-review.md` 的做法起七路，范围用 02-dev-report 里的起止 commit（未提交的改动用 `git diff HEAD`）。与独立跑 `/cross-review` 的差别只有三点：

1. **阵营 A**：三路外部审查模型的命令、共用 prompt、只读核对、分片规则照 cross-review.md 第 2 节（模型见 roles.md 配置表）；prompt 末尾追加 03-qa-report.md 里 QA 标注的「重点 review」项。配置表里没配的那一路就不起，覆盖表写「未配置」。
2. **阵营 B**：三个 pr-review-toolkit agent（`code-reviewer` 规范约定 / `silent-failure-hunter` 错误处理与静默失败 / `code-simplifier` 简化优化）+ Skill 起 `simplify`（**本阶段允许它自动修复**，修完的改动列进修复清单）。
3. **结果由你处理**，不只出报告（见下方「汇总」）。

**所有 tool call 写在同一 message 内**，串行发就白做了。

每路 prompt 都带上 cross-review.md「重复实现与兄弟代码检查」一节的要求（主动搜仓库，不只读 diff；重复或兄弟漏修必须给出已有实现 / 兄弟位置的 file:line；四种固定形状）。

每路 prompt 也带上这些重点核对项（来自 `review-learnings.md`）：逐个检查出错 / 跳过 / 截断分支谁能看到；PR 描述有没有写「旧代码×新数据」「新代码×旧数据」两个部署窗口；改了字段语义时读取点是否都同步、需求里的交付项是否真的接上了线；「测试通过」的声明抽查复跑。

流程规则：
- 审查范围按真实 commit 区间界定，不用 `main...HEAD` 扫进无关文件。
- 只有 2 处调用的代码不提抽取（3 处才抽）。
- 多路共识先核实事实前提；单路意见不因为少数而降权。

## 汇总

- 严重度、共识判定和升档规则照 cross-review.md 第 3 节和项目 CLAUDE.md（P0–P2 必须修或按四种逃生口写明拒修理由，P3 交用户）。
- **两阵营命中同一处 → 高置信度，优先修**
- 有问题 → 逐条决定：自己 spawn Developer teammate 修（执行者按 roles.md 分配）/ 标 follow-up / 标 🔴 blocker 交主 Lead 找用户决策
- **修复后的验证**：每个修复列出它影响到的 AC#，按 qa.md 的方法只重跑这些 AC#（或交给一个 QA subagent 定向重跑），结果写进修复清单。修复本身不再起第二轮七路评审（一遍过）
- **沉淀规范**：对照 `review-learnings.md`，本次命中的规则在「命中记录」各记一次（只记 P0–P2 实际修了的）；某类问题第 2 次出现、或「观察中」的条目再次出现 → 向用户提议追加；某条规则连续 10 次 review 没再出现 → 提议删除（计数口径：只数改动涉及该规则适用范围的 review，例如纯文档改动不计入「数据迁移」规则的次数）。增删都要用户同意
- 无问题 → 进 Doc Engineer

## Doc Engineer

Review 处理完后 spawn subagent（最便宜模型），输入 03-qa-report.md 的文档偏离清单、02-dev-report.md 的文件变更清单、项目 `docs/features/` 和 `docs/requirements/` 列表。

任务：代码变更 vs docs/ 一致性检查、更新对应文档（按 `~/.claude/docs-standards.md`，三位数字编号 + 状态标识 + 索引）、跨文件术语一致性、输出变更清单（`文件 | 改了什么 | 依据`）。

## 写 04-review.md

不写不算完。三段式（TL;DR / 详细产出 / 给下一棒的输入），头部标 `状态：✅ 完成 / 🟡 有 follow-up / 🔴 有 blocker | 时间 | 审查范围 commit`。样例：`examples/favorites/.kickoff/req-012-favorites/04-review.md`。

详细产出含：各路 review 结果（按阵营分组，每路发现几个/修了几个，含覆盖表）、修复清单表（`问题 | 严重度 | 发现者 | 处理 | 位置 | 受影响 AC# 复验结果`，位置给 file:line 或 commit hash）、拒修清单（引用哪一种逃生口）、Doc Engineer 变更表、规则沉淀提议、反馈历史。

给主 Lead 的输入必须含：**能否归档**（有 blocker 就是否）、归档目标路径、PR 描述草稿（含部署窗口一段）、建议下一步（基于 progress.md 或 requirements/ 的待办给具体建议）、需要用户决策的 blocker 明细。

## 被重启时

主 Lead 带用户新反馈重启你 → 先读 04-review.md 已有内容 → 反馈追加到「反馈历史」段 → 据此决定只重跑某一路、重跑全部、还是重新触发 Doc Engineer。
