# owl-flow

一套给 Claude Code 用的 AI 协作开发工作流：人只做四类决定（定需求、批方案、合并 PR、放行发布），拆解、实现、测试、评审、文档同步交给 AI，每个阶段的产出都写进文件。

它是一个人带 AI 做全栈产品（Web + 移动端 + 后端）时一点点攒出来的，每条规则背后都对应过一次真实踩坑：AI 越权 push、改界面顺手删功能、同一件事被不同会话写好几份、兜底默认值吞掉错误、单测全绿但界面一点就错、上下文一丢就从头来。完整说明（13 张图 + 一次完整走查）见 [docs/workflow.html](docs/workflow.html)，下载后用浏览器打开。

## 适合谁 / 不适合谁

**适合**：已经有用户、改错了有代价的产品；跨端（Web + App + 后端）、常有数据迁移或接口变更；一个人或小团队用 Claude Code 做大部分实现，想让 AI 多干活又不失控。

**不适合**：每天都在推翻重来的探索期原型（Full 流程的方案审批和七路评审只会拖慢你）；不能把代码发给第三方模型的项目（交叉评审依赖外部模型，纯 Claude 也能跑但评审弱很多）；不想维护外部 CLI 参数和规则库的人。

代价写在前面：Full 任务慢（需求文档、审批、QA 实操、七路评审）、贵（多模型并行），评审会误报、要人判断，外部 CLI 的参数和模型会变。分级就是为了压住这些代价——只有跨模块或改数据模型的任务才走 Full。

## 流程总览

![全流程总览：左栏是人的决定，右栏是 AI 的步骤](docs/overview.svg)

| 量级 | 判断依据 | 流程 |
|---|---|---|
| Quick | 单文件、改文案 / 配置、明确小 fix | 直接改 → 交人验收 |
| Standard | 单模块功能、逻辑变更范围可控 | 一个执行者实现 → 文档同步 → 一轮 review → 交人验收 |
| Full | 跨模块、架构变更、数据模型 / API 契约 | `/kickoff`：需求文档 → 方案审批 → Dev → QA → 交叉评审 → 文档 → 开 PR |

所有档位：删了用户可见功能 → 另起 agent 做删除审核；push / 合并 / 部署 / 发版每次都要人当场说。

## 安装：把这段贴给你的 agent

在 Claude Code 里粘贴下面这段，agent 会按 [INSTALL.md](INSTALL.md) 完成全部步骤：取仓库、检查环境、处理和你已有文件的冲突、注册 hook、按你装了哪些 CLI 配模型表、验证、汇报。覆盖你已有的文件或改 `settings.json` 之前，它会先给你看改动。

```text
帮我安装 owl-flow（Claude Code 工作流）：读 https://raw.githubusercontent.com/sanvibyfish/owl-flow/main/INSTALL.md ，按里面的步骤执行。
```

<details>
<summary>手动安装</summary>

```bash
git clone https://github.com/sanvibyfish/owl-flow.git ~/.owl-flow && cd ~/.owl-flow
./install.sh --dry-run    # 先看会复制哪些文件；有同名文件会列出来
./install.sh              # 有冲突时报错退出；加 --backup 会先把旧文件改名备份再装
```

然后：把 [templates/settings.hook.json](templates/settings.hook.json) 合并进 `~/.claude/settings.json`；按你手里的模型和 CLI 改 `~/.claude/kickoff/roles.md` 顶部的「模型与工具配置」表（唯一需要配模型的地方）。装好的文件清单在 `~/.claude/.owl-flow-manifest`，卸载见 [INSTALL.md](INSTALL.md#卸载)。

</details>

## 上手顺序（6 级台阶）

不要一次全搬。每一级都能单独用，下一级等真遇到对应的问题再加。

| 级 | 加什么 | 什么时候加 | 解决什么 |
|---|---|---|---|
| 1 | 全局 `CLAUDE.md` | 第一天 | 一遍过、不写 fallback、先找现成的、每行可追溯；三档分级；删除审核；PR 只由人合并 |
| 2 | 项目 `CLAUDE.md`（`/init-project` 或照 [templates/CLAUDE.project.md](templates/CLAUDE.project.md) 填） | 开始在某个项目里用 | 模块边界、验收工具、评审分级 P0–P3 与修复规则、重复实现检查 |
| 3 | `/cross-review`，先接一个外部模型 | 开始走 PR 时 | 自己审自己的盲区；重复实现和同类漏修 |
| 4 | `/handoff` + 启动 hook | 常开长会话时 | 上下文被压缩或清空后自动接棒 |
| 5 | `/req-html` + `/kickoff` | 跨端、改数据模型的需求多了 | 方案先审批再写代码；Dev / QA / Review 靠文件交接；QA 像用户一样实测 |
| 6 | 规则库 `review-learnings.md` + 复盘提醒 | 不用提前写 | 评审里反复修过的问题变成派活时的规则；踩坑后主动问要不要复盘 |

第 1–2 级只需要 Claude Code 本身；第 3 级起需要至少一个外部审查 CLI；第 5 级的 QA 需要浏览器 / 设备自动化工具。

想先看一遍完整产物：[examples/favorites/](examples/favorites/) 是虚构需求「给笔记 App 加收藏」走完 `/kickoff` 留下的全部文件（需求摘要、四份阶段报告、PR 描述），包括一次 QA 打回和一次评审两路共识升档。

## 按你的需求调整：把这些贴给你的 agent

装完以后，这套规则是作者的习惯，不一定适合你。不用手改：把下面的提示词贴给 Claude Code，按你的情况改掉尖括号里的内容。规则都在 `~/.claude/` 下（`CLAUDE.md`、`commands/`、`kickoff/`、`docs-standards.md`），提示词里已经要求 agent 先给你看改动再写。

所有调整共用的三条要求，已写进每段提示词的末尾，自己写新提示词时也带上：
- 每类配置只改它的唯一出处（模型 → `roles.md` 顶部的表；文档 → `docs-standards.md`；评审规则 → `review-learnings.md`），引用它的地方同步改，不在别处另写一份。
- 写入前给出 diff，等我确认。
- 改完 grep 一遍旧说法，确认没有残留的矛盾描述。

**1. 先让 agent 通读一遍，按你的情况给出调整清单（推荐第一步）**

```text
读 ~/.claude/CLAUDE.md、~/.claude/commands/、~/.claude/kickoff/、~/.claude/docs-standards.md 全部内容（这是我刚装的 owl-flow 工作流）。
我的情况：<团队几个人 / 技术栈 / 有没有移动端 / 有没有线上用户 / 每周发版几次 / 能用哪些外部模型>。
列一张表：哪些规则对我不适用或太重、建议怎么改、改哪个文件哪一段、为什么。先只出清单，不改文件，我逐条确认后再改。
```

**2. 换模型，或者只有 Claude**

```text
我手里的模型和 CLI 是：<比如 只有 Claude Code / 有 Codex 没有 pi / 低成本实现想用 <某 CLI + 某模型>>。
按这个改 ~/.claude/kickoff/roles.md 顶部「模型与工具配置」表，没有的路标「未配置」并写明谁接手；同步改 commands/cross-review.md 和 kickoff/dev.md 里的命令示例和参数说明，删掉我没装的 CLI 的已知坑说明。
每类配置只改唯一出处、引用处同步；写入前给 diff 等我确认；改完 grep 旧模型名确认无残留。
```

**3. 调整分级和流程轻重**

```text
我觉得 <Full 流程太重 / Standard 的门槛太低 / 想加一档>。我的项目里通常 <描述常见任务的规模>。
改 ~/.claude/CLAUDE.md 的「流程路由」表，判断依据要写成能对号入座的条件（改了几个模块、有没有改数据模型 / 接口），并同步 commands/kickoff.md 里对应的说明。
每类配置只改唯一出处、引用处同步；写入前给 diff 等我确认；改完 grep 一遍确认无矛盾。
```

**4. 调整人要亲自做的决定**

```text
作者的规则是 push、开 PR、合并、部署、发版每次都要人当场说。我想改成：<比如 功能分支允许 agent 自己 push 和开 PR，合并和部署仍要我说>。
改 ~/.claude/CLAUDE.md 里「PR 与分支」和相关段落，以及 commands/kickoff.md、kickoff/review.md 里收尾阶段的说法，保证各处一致；仍然禁止的动作写成明确的禁止句。
写入前给 diff 等我确认；改完 grep「push」「合并」「部署」确认没有互相矛盾的描述。
```

**5. 调整文档分类和存放**

```text
我的文档习惯：<比如 需求写在 Notion / 不用 Artifact，HTML 直接入库 / 不需要 releases 和 audits / 文档用英文写>。
按这个改 ~/.claude/docs-standards.md 的「文档分类」表、编号规则和模板，删掉我用不上的类别；同步 commands/init-project.md、skills/req-html/SKILL.md、kickoff/plan.md 里引用文档位置的地方。
每类配置只改唯一出处、引用处同步；写入前给 diff 等我确认；改完 grep 被删类别的目录名确认无残留。
```

**6. 改写作规范**

```text
docs-standards.md 的「写作规范」里，<这几条> 不符合我的习惯，我想要的是：<描述，或贴一篇你认为写得好的文档>。
如果我贴了范文，先从范文里归纳出结构和用词规则，列给我确认，再改进「写作规范」一节。
写入前给 diff 等我确认。
```

**7. 换 QA 验收工具**

```text
我的项目用 <Playwright / Cypress / Maestro / 只有单元测试> 做验收，没有 <agent-browser / agent-device>。
改 ~/.claude/kickoff/qa.md 和项目模板 ~/.claude/templates/CLAUDE.project.md 的验收工具部分，写明用什么命令跑、截图放哪、失败怎么报告。
写入前给 diff 等我确认；改完 grep 旧工具名确认无残留。
```

**8. 评审规则库：清空重来，或删掉不适用的**

```text
看 ~/.claude/kickoff/review-learnings.md 的 17 条规则。我的项目是 <技术栈 / 有没有数据库 / 有没有付费调用 / 有没有前端>。
标出哪些规则在我的项目里根本不会出现（附理由），建议删掉；其余保留。或者：<清空第一节，只保留增删机制，让规则从我自己的评审里长出来>。
同步 kickoff/dev.md、qa.md、review.md 里引用规则编号的地方。写入前给 diff 等我确认。
```

**9. 把你原有的习惯合进来**

```text
这是我以前的 CLAUDE.md / 规则：<贴内容，或给备份文件路径 ~/.claude/CLAUDE.md.bak-owlflow-*>。
和现在的 ~/.claude/CLAUDE.md 对比：重复的不加；不冲突的追加到「我的补充规则」一节；冲突的逐条列出两边原文让我选。
写入前给 diff 等我确认。
```

**10. 用一段时间后：让规则跟着你的项目长**

```text
回顾最近 <N 次 / 两周> 的 /cross-review 报告和 docs/postmortem/，找出反复出现、但 ~/.claude/kickoff/review-learnings.md 和 CLAUDE.md 里还没有的问题类型，每条附两次出处；同时找出连续多次没再出现的规则。
按 review-learnings.md 开头的「怎么增删」提议增删，不自己改，我确认后再写入并更新「更新记录」。
```

## 目录说明

```
owl-flow/
├── INSTALL.md                         给 agent 执行的安装步骤
├── install.sh                         复制 claude/ → ~/.claude/；--dry-run 预演，--backup 备份冲突文件
├── claude/                            与 ~/.claude/ 布局一一对应
│   ├── CLAUDE.md                      全局指令：铁律、分级、删除审核、复盘提醒、PR 与发版规则
│   ├── docs-standards.md              文档分类、写作规范、编号 / 模板 / 索引 / 状态；需求正文两种存放方式
│   ├── commands/
│   │   ├── kickoff.md                 Full 流程入口：Plan → Dev → QA → Review，进度靠文件判断
│   │   ├── cross-review.md            七路并行评审（3 外部模型 + 4 Claude 侧），只出报告
│   │   ├── handoff.md                 写三句话交接包
│   │   ├── postmortem.md              结构化复盘
│   │   └── init-project.md            给项目生成 CLAUDE.md 和 docs/ 骨架
│   ├── kickoff/
│   │   ├── plan.md  dev.md  qa.md  review.md   四个阶段的细则
│   │   ├── roles.md                   模型与工具配置表（唯一出处）、角色、团队约束
│   │   ├── review-learnings.md        评审沉淀的 17 条规则 + 增删机制
│   │   ├── low-cost-model-style.md    低成本实现模型的写法规范（带退役条件）
│   │   └── scripts/smell-scan.sh      扫低成本模型交回 diff 里的多余写法
│   ├── skills/req-html/               需求 → HTML 架构文档 / 设计稿；shell.html 是起始模板
│   └── hooks/session-handoff.sh       SessionStart：读交接包、列出在跑的 /kickoff
├── templates/
│   ├── CLAUDE.project.md              项目 CLAUDE.md 模板（install 后在 ~/.claude/templates/）
│   └── settings.hook.json             SessionStart hook 配置片段
├── examples/favorites/                虚构需求的一整套产物，可照抄格式
└── docs/
    ├── workflow.html                  完整说明（图文）
    └── overview.svg                   流程总览图
```

## 文档管理

AI 每次会话都从零开始，靠文档接上之前的决定。所以文档按「回答什么问题」分类，每类有固定的写的时机、写的人和生命周期，规则在 [claude/docs-standards.md](claude/docs-standards.md)：

| 目录 | 回答什么 | 谁、什么时候写 |
|---|---|---|
| `docs/requirements/` | 要做什么、怎么做、怎么验收 | 主会话，动手前（`/req-html`、`/kickoff`） |
| `docs/features/` | 现在的系统是什么样 | Doc Engineer，Review 之后同步；行为变了就改 |
| `docs/fixes/` | 线上哪个 bug、根因、哪个版本修好 | 修复者，发布时 |
| `docs/postmortem/` | 为什么出事、怎么不再出 | `/postmortem`，复盘提醒触发 |
| `docs/releases/` | 这个版本带了什么、怎么上线和回滚 | 发版者，每次发版 |
| `docs/audits/` | 某次全面体检查出什么、修到哪了 | 审查编排者 |
| `docs/guides/`、`docs/deployment/` | 某件事怎么操作 | 第一次做完一件会重复的事 |
| `docs/research/` | 调研结论和依据 | 调研者 |
| `docs/progress.md` | 在做什么、欠什么、待复盘什么 | 主会话，随时 |
| `docs/HANDOFF.md` | 留给下一会话的三句话 | `/handoff`，接棒后删除 |

写作规范同一份文件里有：开头一句话定性、节标题就是结论、现象和根因分开、已拍板和未拍板分开、数字给精确值并从数据源数、写绝对日期和 `file:line`、失败条件枚举到具体状态、先说什么不变再说改了什么。每类文档都有模板和索引格式。

## 模型分配（作者 2026-12 在用的默认值）

按「活有多难、错了多贵」分配：拍板和最难的部分给最强的模型，照规格干活给中档，大批量非 UI 代码给便宜模型，评审专门找不同家族的模型来挑错。

| 谁干活 | 用什么模型 | 干什么 |
|---|---|---|
| 主会话（Lead） | Claude Opus | 判级、拆任务、写需求和方案、派活、验收 diff；自己不写成规模的代码 |
| 强推理实现 | Claude Opus；全局最难的单点用 Claude Fable（一次任务最多 1 个） | 规格模糊或牵动全局的 UI、Review 编排 |
| 中档实现 | Claude Sonnet | 规格已定死的 UI、QA 实操、逐任务验收 |
| 低成本实现 | pi CLI + DeepSeek V4.1 Flash（`:max` 思考档） | 非 UI 的代码、脚本、测试、文档；交回的 diff 先过 `smell-scan.sh` 再验收 |
| 外部审查 1 | Codex CLI + gpt-6.2-sol（xhigh） | `/cross-review` 阵营 A；Plan 阶段需求查漏 |
| 外部审查 2 | pi CLI + DeepSeek V4.1 Flash（`:max`） | 同上 |
| 外部审查 3 | Antigravity CLI（`agy`）+ gemini-4-neon-high | 同上 |
| Claude 侧审查 | pr-review-toolkit 三个 agent + `/simplify` | `/cross-review` 阵营 B |
| 汇总 / 文档同步 | Claude Haiku | cross-review 报告汇总、Doc 阶段同步文档 |

- 模型更新很快，**换模型只改 `~/.claude/kickoff/roles.md` 顶部那张表**（唯一出处，这里只是摘要），再同步命令示例里的模型参数。用 agent 安装时，它会按你装了哪些 CLI 改这张表。
- 没有低成本实现 CLI：这部分交给 Sonnet。外部审查至少接 1 路，缺的路在报告覆盖表里标「未配置」。
- 外部审查专门选非 Anthropic 模型：同一家族的模型盲区重叠，「两路独立命中同一处」才是可信的共识信号。

## 需要哪些外部工具

| 工具 | 必需？ | 用在哪 |
|---|---|---|
| [Claude Code](https://code.claude.com/docs) | 必需 | 全部。`/kickoff` 用到 Plan 模式、Agent 工具（子 agent）、Skill 工具 |
| git、[GitHub CLI `gh`](https://cli.github.com/) | 必需 | 分支、diff、开 PR |
| pr-review-toolkit 插件（`code-reviewer` / `silent-failure-hunter` / `code-simplifier`） | `/cross-review` 阵营 B 需要 | Claude 侧审查。没装就少这三路 |
| 外部审查 CLI，至少一个：[Codex CLI](https://github.com/openai/codex)、[pi](https://github.com/badlogic/pi-mono)、Antigravity CLI（`agy`） | 可选，强烈建议至少一个 | `/cross-review` 阵营 A、Plan 阶段需求查漏 |
| 低成本实现 CLI（默认 pi + DeepSeek V4.1 Flash） | 可选 | 非 UI 实现外包；没有就交给 Claude Sonnet |
| 浏览器自动化：agent-browser 或 Playwright | `/kickoff` QA 需要（Web） | 实际操作、断言、截图 |
| 设备自动化：agent-device、Appium 或 Maestro | `/kickoff` QA 需要（移动端） | 模拟器操作、截图 |
| claude.ai Artifact 工具 + 私有对象存储（如 rclone 管理的 S3 兼容桶） | 可选 | `/req-html` 方式 A：发布 + 备份。没有就用方式 B，HTML 直接入库 |
| headless Chrome | 可选 | 发布 HTML 前截图检查 |

几点要先知道：

- **嵌套派发**：Dev / Review 编排 agent 会再派 agent。你的 Claude Code 版本不允许子 agent 再派 agent 时，由主会话按 `dev.md` / `review.md` 的分配直接派发。
- **外发范围**：外部审查会把 diff 和它读到的文件发给第三方模型。有不能外发的路径，写进项目 CLAUDE.md，`/cross-review` 的 prompt 会带上。
- **外部 CLI 会变**：参数、模型名、满载报错都会随版本变。各 CLI 的已知坑写在 `commands/cross-review.md` 和 `kickoff/dev.md` 里，换版本先跑 `--help` 核对。

## 许可

[MIT](LICENSE)
