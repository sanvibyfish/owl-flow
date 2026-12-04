双阵营并行 code review：跨模型、跨工具交叉验证，覆盖单模型盲区。

固化项目 CLAUDE.md 的 review 协议，独立可调用，不依赖 /kickoff 流程。模型与工具以 `~/.claude/kickoff/roles.md`「模型与工具配置」表为准；表里没配的外部审查模型就不起那一路。

## 1. 解析范围

| `$ARGUMENTS` | 含义 | 前置动作 | 外部审查用的 diff 命令 |
|------|------|-----------------|----------------|
| 无参 | **默认** `git diff main..HEAD` | — | `git diff main..HEAD` |
| `HEAD~N` | 最近 N 个 commit | — | `git diff HEAD~N..HEAD` |
| `<a>..<b>` | 自定义范围 | — | `git diff <a>..<b>` |
| `path/to/file` | 指定文件 | — | `git diff main..HEAD -- <path>` |
| `#<PR号>` | GitHub PR | 先 `gh pr checkout <PR号>` 切分支 | `git diff <PR base>..HEAD` |
| 未提交改动 | staged + unstaged + untracked | — | `git diff HEAD` + `git status --porcelain` 取 untracked |

diff 为空直接返回「无变更可审查，是否要指定其他范围？」。记录 diff 行数和文件数，报告要用。

范围按真实 commit 区间界定；分支上混了别的工作时，用起止 commit 而不是 `main..HEAD`，否则会扫进无关文件。

## 2. 七路并行启动

**全部 tool call 必须写在同一 message 内，串行发就白做了。**

### 共用 review prompt（三路外部审查原样使用）

```
Review <diff 命令>. Run it yourself and read full files when a hunk lacks context. Focus on: logic errors, edge conditions, security vulnerabilities, race conditions, error handling gaps. Also, do not judge from the diff alone: for every new API call, business flow (request + error / paywall / concurrency handling) or helper in the diff, git grep the repo (path, endpoint, event or i18n key names) for an existing implementation and report a duplicate with the existing file:line; for every bug fix, grep the same code shape elsewhere and report unfixed siblings with file:line. Always check four shapes: check-then-write not atomic (quota, 'already done', reward); client-controlled fields without bounds or validation; model calls without atomic quota reservation or abuse ceiling; charge and consumption split across two requests. For each issue output: severity (critical/major/minor), file:line, problem, suggested fix. Do not modify any file.
```

把 prompt 写进文件 `<out>.prompt`，命令里用 `"$(cat <out>.prompt)"` 传入。三路外部模型的 prompt 焦点**故意保持一致**：共识判定靠的是不同模型对同一处的独立命中，若各给各的焦点，共识信号就失效了。

**外发前确认**：外部审查会把 diff 和它读到的仓库文件发给第三方模型。项目里有不能外发的代码（密钥、客户数据、受合同约束的模块）时，在项目 CLAUDE.md 里写明排除路径，并在 prompt 里列出「不要读这些路径」。

### 阵营 A（外部模型，覆盖 Claude 盲区）

三路都用 `Bash(run_in_background: true)` 起（前台阻塞会破坏并行），**cwd 必须是被审仓库**，起之前先 `git status --porcelain > <out>.before`。

**外部审查 1 — Codex CLI**（模型见 roles.md 配置表）：

```bash
codex exec --sandbox read-only \
  -c model="gpt-6.2-sol" \
  -c model_reasoning_effort="xhigh" \
  "$(cat <out>.prompt)" \
  < /dev/null > <out>-1.md 2> <out>-1.err
```

- **必须 `< /dev/null`**：后台起时 stdin 不是终端，CLI 会等待额外输入一直挂住、零产出（三路都一样）
- `codex review` 的 `--base` / `--commit` 与自定义 prompt 互斥，所以统一走 `codex exec` 只读沙箱，范围和焦点都写进 prompt
- 模型和 effort 显式传，别依赖可能漂移的本地 config；CLI 参数会随版本变，跑前 `codex exec --help` 确认
- 报 model at capacity 且退出非 0 → 换同一 CLI 的另一个模型（如上一代）重跑该路，报告里注明模型不同
- 只读沙箱建不了临时目录，跑不了测试，结论是静态阅读得出的

**外部审查 2 — pi CLI**（模型见 roles.md 配置表）：

```bash
pi -p \
  --provider <你的 provider> \
  --model <你的 provider>/deepseek-v4.1-flash:max \
  --no-session \
  -t read,bash \
  "$(cat <out>.prompt)" \
  < /dev/null > <out>-2.md 2> <out>-2.err
```

- provider 和 model 前缀必须一致，密钥在 pi 里配置；同名模型挂在多个 provider 下时，只有配了 key 的那个能用，写错会认证失败
- 思考档只写该模型支持的取值；写了不支持的档位可能**静默退化成不思考**，跑前查一次该模型的可选档位
- `-p` 必须给，否则进 TUI 挂住；`-t read,bash` 是工具白名单，给它读文件和跑 git 的能力、同时挡掉 edit/write（对应 §4「不自动修代码」）
- pi 没有 git 集成，范围只能靠 prompt 里的 diff 命令让它自己跑
- 与低成本实现共用「同一时间 1 个 pi 进程」的限制（roles.md）

**外部审查 3 — Antigravity CLI**（模型见 roles.md 配置表）：

```bash
agy \
  --model gemini-4-neon-high \
  --mode plan \
  --dangerously-skip-permissions \
  --print-timeout 0 \
  -p "$(cat <out>.prompt)" \
  < /dev/null > <out>-3.md 2> <out>-3.err
```

- 确认调用的是命令行版 `agy`，不是 IDE 自带的同名启动器（后者只会打开窗口、不输出结果）；`which -a agy` 看清楚，必要时写绝对路径
- 模型 ID 用 `agy models` 查；`-p` 放在最后紧跟 prompt，否则会把别的参数当成 prompt
- 无头模式不能弹权限确认，不加 `--dangerously-skip-permissions` 一跑命令就被拒、零输出
- **`--mode plan` 和沙箱参数都挡不住写文件**。只读全靠 prompt 里的 “Do not modify any file”
- 慢：小范围也要几分钟

**三路跑完都要核对只读**：`git status --porcelain` 跟 `<out>.before` 比，多出改动就在覆盖表标 ⚠️，并告诉用户改了哪些文件，不要自己还原。

**大 diff（>~3k 行 / 数十个文件）**：让外部 CLI 一次读整个分支会挂很久零输出。按主题分片（安全/服务端、Web UI、移动端 UI…），每片一个进程，prompt 里列文件清单让它自己 `git diff <range> -- <file>`；不要把 diff 内容塞进 prompt。分片后 pi 仍然串行跑。

### 每一路都要做：重复实现与兄弟代码检查

只读 diff 发现不了「别处已经有一份」和「同样的写法别处没修」——不同会话各写一份同样的接口调用、复制路由后只修一份，是重复与不一致的主要来源。所以七路的 prompt 都要求审查者**主动去仓库里搜**：

- diff 里每个新增的接口调用、业务流程（请求 + 错误 / 付费墙 / 并发处理）、工具函数：`git grep` 路径、接口名、埋点名、文案 key，找已有实现。找到了就报，**必须写出已有实现的 `file:line`**，只说「可能重复」不算。
- diff 里每个 bug fix：照被修代码的形状 grep 同类写法，列出没修的兄弟位置（`file:line`）。
- 固定检查四种形状：先查后写不在同一事务 / 不是原子操作；客户端可控字段没有上限或校验；调模型没接原子额度预占或滥用上限；扣费与消耗分在两个请求里。
- 严重度按项目 CLAUDE.md「重复实现检查」定（项目没写就按：重复 → P2，两份行为已不一致 → P1）。规则正文以项目 CLAUDE.md 为准，这里不重复。

### 阵营 B（Claude 侧 agent + skill）

Agent tool 起三个 pr-review-toolkit agent（`code-reviewer` 代码规范与 CLAUDE.md 约定 / `silent-failure-hunter` 错误处理与静默失败 / `code-simplifier` 简化建议），Skill tool 起 `simplify`（args: `review-only on <range>, output suggestions without applying`）。

每个 prompt 都要带：审查范围（diff 命令 + 文件列表）、项目 CLAUDE.md 关键约束摘要、上面「重复实现与兄弟代码检查」的要求、输出格式要求（`file:line + 严重度 + 问题 + 建议`）。

## 3. 汇总

等齐七路。总输出 > 8K token → spawn aggregator subagent（最便宜模型）整理，否则主对话直接整理。

**共识 = 两路及以上指出同一个问题**：先按问题和证据归并（同一根因、同一后果），行号只用来定位（±5 行内的才考虑合并）。同一片代码上的不同问题不合并。

**严重度**：各路的 critical / major / minor 按项目 CLAUDE.md 的 P0–P3 映射；共识自动升一档，但不跨 P3 边界（P3 共识不升 P2）。共识先核实事实前提再落锤（不同模型训练数据有重叠，可能一起错）；单路意见不因为是少数而降权。

报告结构：范围（文件数 / 行数 / 用时）→ 🔴 共识问题（标注命中的路 + severity + 问题 + 建议）→ 🟡 单路问题 → 各路覆盖表（✅ 完成 / ❌ 失败 + 原因 / ⚠️ 越权写文件 / 未配置）→ 建议下一步（共识问题走 `/kickoff 修复 cross-review 报告中的共识问题`，单路问题让用户点号码）。

**缺路的影响**：覆盖表里写清这次少了哪几路。外部审查一路都没跑成时，报告开头注明「只有 Claude 侧审查，异构覆盖缺失」，由用户决定是否重跑后再合并。

**沉淀规范**（报告末尾加一节）：对照 `~/.claude/kickoff/review-learnings.md`，列出本次 P0–P2 命中了哪几条规则、有没有第 2 次出现的新问题类型（附两次出处）、有没有连续 10 次没再出现的规则。只提议，不自己改；用户同意后再更新该文件的规则、「命中记录」和「更新记录」。

## 4. 边界

- **不自动修代码**，本命令只产出报告。修复走 /kickoff 或用户明确指令
- `/simplify` 和 `code-simplifier` 都**只取建议**，即使它们默认带修复模式也不让改
- 一次只跑一轮，不递归 review
- 任何一路失败（外部 CLI 退出码非 0 或找不到命令、subagent 报错）→ 覆盖表标 ❌ + 原因，用剩下的路继续出报告。单路存活也出，提示「覆盖度低，可重试」

$ARGUMENTS
