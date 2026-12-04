初始化或升级项目的开发工作流。

先看 `CLAUDE.md` 是否存在，决定走哪个模式。

## 模式 A：全新项目（CLAUDE.md 不存在）

1. 缺什么问什么：项目名 + 一句话描述、目标用户、技术栈、当前阶段（从零开始 / 已有代码）
2. 基于 `~/.claude/templates/CLAUDE.project.md` 生成 `CLAUDE.md`：填项目信息、常用命令、验收工具、文档索引（用不上的删掉，如无设计规范就删设计规范一节）、Module Boundaries 表（读代码目录结构推断）。评审分级与修复规则、重复实现检查两节原样保留。**总行数 80-120，绝不超过 150**
3. `ln -s CLAUDE.md AGENTS.md`（相对路径，便于 clone / 仓库迁移；git 以 mode 120000 入库）。目的是 Claude Code 和 Codex 等其他 agent 共享单一数据源，不维护两份漂移：
   - 标题写 `# CLAUDE.md / AGENTS.md`
   - 顶部声明「只编辑本文件，AGENTS.md 是软链」
   - 末尾全局规范引用并列两端路径（Claude `~/.claude/CLAUDE.md` / Codex `~/.codex/AGENTS.md`）
4. 建 `docs/`：`progress.md`（空模板，四段 In Progress / Done / Pending Issues / Notes）+ `memory/` `postmortem/` `features/` `requirements/` 目录。其他类别（`fixes/` `releases/` `audits/` `guides/` `research/`）等第一次要写时再建，分类见 `~/.claude/docs-standards.md`「文档分类」。只建必要的，不放空文档占位
5. 用户给了产品文档 → 产品规格进 `docs/product-spec.md`，需求拆分进 `docs/requirements/`
6. 没有 git 就 `git init` + 按技术栈生成 `.gitignore`（`.kickoff/` 是否入库由用户定：入库便于多机接棒，不入库仓库更干净）
7. 摘要里提醒：通用命令已在 `~/.claude/commands/` 无需重复创建（会话生命周期 `/handoff`（新会话由 SessionStart hook 自动接棒）`/postmortem`；任务流程 `/kickoff` `/cross-review`）

## 模式 B：已有项目（CLAUDE.md 已存在）

**不覆盖任何现有内容，只补缺。**

| 检查项 | 缺失时的动作 |
|--------|-------------|
| Module Boundaries 表 | 读代码目录结构推断，追加到 CLAUDE.md |
| 评审分级与修复规则 / 重复实现检查 | 从 `~/.claude/templates/CLAUDE.project.md` 追加对应两节 |
| docs/ 子目录 | 建缺的，不动已有目录和文件 |
| docs/progress.md | 只在不存在时建空模板 |
| .gitignore | 只在不存在时建 |
| AGENTS.md 软链 | 不存在 → `ln -s CLAUDE.md AGENTS.md`。已是独立文件 → 先 `diff CLAUDE.md AGENTS.md`，无独有内容再转软链；有独有内容先合并进 CLAUDE.md 并提示用户 |

输出升级报告，[新增] / [跳过] 逐条列出，末尾声明已有内容未被修改。

$ARGUMENTS
