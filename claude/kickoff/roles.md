# 角色分层与团队约束

> spawn 团队 / 分配模型前必读。

## 模型与工具配置（唯一出处）

其他文件只写角色名（强推理模型 / 中档模型 / 低成本模型 / 外部审查模型 1–3 / 最便宜模型），命令示例里的模型名都以这张表为准。**模型迭代快，换模型只改这张表**，再把命令示例里的模型参数同步一下。

| 角色 | 选型要求 | 默认（作者 2026-12 在用） | 可替换为 |
|---|---|---|---|
| 主会话（Lead）+ Plan + 强推理实现（规格模糊或牵动全局的 UI、Review 编排） | 推理最强 | Claude Opus（Agent 工具 `model: opus`）；全局最难的单点可用 Claude Fable（`model: fable`），一次任务 0–1 个 | 你手里最强的 Claude 模型 |
| 中档实现：规格已定死的 UI、QA、逐任务验收 | 中档，便宜一些、照规格干活稳 | Claude Sonnet（`model: sonnet`） | 任一中档 Claude 模型 |
| 低成本实现：非 UI 的代码、脚本、测试、文档 | 便宜；能在命令行里读写文件、跑 bash | pi CLI + DeepSeek V4.1 Flash（`deepseek-v4.1-flash:max`，`:max` 是思考档） | 任何能无头运行、能改文件的 coding CLI + 便宜模型；没有就交给中档模型 |
| 外部审查 1 | 非 Anthropic 模型；能只读跑 git | Codex CLI + `gpt-6.2-sol`，`model_reasoning_effort="xhigh"` | 任一能只读读仓库的外部 CLI |
| 外部审查 2 | 同上 | pi CLI + DeepSeek V4.1 Flash（`:max`） | 同上 |
| 外部审查 3 | 同上 | Antigravity CLI（`agy`）+ `gemini-4-neon-high` | 同上 |
| 汇总 / 文档同步（Doc Engineer、cross-review aggregator） | 最便宜 | Claude Haiku（`model: haiku`） | 最便宜的 Claude 模型 |

- **外部审查至少接 1 路**，缺哪路就在 `/cross-review` 里少起哪路（覆盖表标「未配置」）。纯 Claude 也能跑整套流程，但交叉评审弱很多：同一家族的模型盲区重叠，共识信号的价值主要来自不同训练数据的模型独立命中同一处。
- **外部 CLI 的 provider、密钥在各 CLI 里自己配置**（如在 pi 里配置你自己的 provider），不写进这些文件。命令示例里的 `<你的 provider>` 换成你配好的名字。
- 外部审查和低成本实现若是同一个 CLI（默认都是 pi），共用下方「同一时间只开 1 个进程」的限制。

## Lead（主 session）

- 任务拆解、协调、质量关卡
- 在 Developer 开始前生成验收标准和测试骨架（TDD）
- 自动判断是否需要并行开发，需要时 spawn teammates
- 团队模式下不直接写业务代码（如果发现自己在写，立即停下 delegate）
- spawn teammate 时必须嵌入完整上下文（teammate 拿不到 Lead 对话历史）：设计决策、文件路径+行号、接口契约、用户修正意见
- 完成任务后主动建议下一步

## Developer（teammate）

- 在 file ownership 范围内写代码 + 测试
- 拿到验收标准 + 测试骨架，实现代码使测试通过
- 遵守项目 CLAUDE.md 开发规则
- 完成后通知 Lead

## QA（功能验证）

- Developer 完成后、Review 前自动触发
- 按验收标准逐条验证功能是否正常工作
- Web 项目：浏览器自动化（示例适配器 agent-browser，或 Playwright）
- Mobile 项目：设备 / 模拟器自动化（示例适配器 agent-device，或 Appium / Maestro）
- 截图记录关键步骤，边界情况验证

## Reviewer（交叉评审）

- **外部审查模型 1–3**：逻辑错误、边界条件、安全漏洞、重复实现（用法见 `~/.claude/commands/cross-review.md`）
- **pr-review-toolkit agents**：代码规范、错误处理、简化优化
- **/simplify**：复用、质量、效率优化

## Doc Engineer（sub-agent）

- Review 通过后自动触发，用最便宜模型
- 代码变更 vs docs/ 一致性检查
- 更新 docs/features/、docs/requirements/ 对应文件
- 术语一致性检查

## 团队约束

- **UI 按规格清晰度分中档 / 强推理，非 UI 默认低成本模型**：
  - **中档模型**：规格已定死的 UI——数值 / 出处明确的规范对齐项、照已有样板的同类页面替换、简单入口 / 提示条 / 文案位。prompt 必须附线框画板、规范条目或样板页 file:line
  - **强推理模型**：规格模糊或牵动全局的 UI——共享组件 / 外壳 / 导航、新页面的第一张样板、宽屏导航架构、查不清根因的布局 bug、合并冲突、原生 UI
  - **低成本模型**：非 UI 实现的外包执行者（API、数据层、脚本、纯逻辑、测试、文档同步、原生非 UI）；它做不了的交 Lead 决定是否升级。非 UI 的活不留给强推理 / 中档模型（包括主 Lead 自己写）——贵的模型留给需要判断的地方
  - **外部审查模型只审查、不实现**：用在 Plan 查需求遗漏和 Review 交叉评审。实现交给它们会失去「异构审查」的意义
  - 门禁：中档模型做的 UI 必须过截图对照线框 + cross-review，查出问题回强推理模型修；QA 排查类推理（误报 / 环境诊断）由 Lead 复核，别直接信结论
  - 混合任务先拆开；Plan 阶段 T# 表的「执行者」列按此填写
- Teammate 数量：合计 3-5 个 Developer（超过 5 个需用户确认，token 消耗线性增长）
- 单个 teammate 不超过 5-6 个子任务（超出则分批或增加 teammate）
- 强推理 teammate 控制 1-2 个，最难单点用的顶配模型 0-1 个（token 成本最高）
- **低成本模型 CLI 同一时间只开 1 个进程**：多进程并发会整批卡死、零输出；批量任务串行跑。用法见 `dev.md`「低成本模型 CLI 用法」
- 外部审查模型的 prompt 必须自包含：范围（diff 命令 + 文件清单）+ 明确输出格式 + 只读要求（它们没有项目全局上下文）
- Lifecycle：完成后由 Lead 统一关闭 idle agents（不手动关，避免异常状态）
- **嵌套派发**：Dev / Review 编排 agent 需要再派 agent。你的 Claude Code 版本若不允许子 agent 再派 agent，就由主 Lead 按 `dev.md` / `review.md` 的分配直接派发，编排 agent 只负责写报告

- **cross-review 沉淀的规范**：`~/.claude/kickoff/review-learnings.md` 记录历次 cross-review 反复修过、与模型无关的问题类型。Developer 派活时贴入相关条目（`dev.md`），QA / Reviewer 按各自清单核对（`qa.md` / `review.md`）。规则的增删由 cross-review 汇总时提议、用户同意后执行：第 2 次出现才加，连续 10 次没再出现就提议删除。低成本模型特有的写法问题另见 `low-cost-model-style.md`。

## 门禁补充约定

- 验收标准用自然语言写，面向人读；测试骨架由 Lead 在拆解阶段生成
- E2E 验收工具（浏览器自动化 / 设备自动化 / 集成测试等）由各项目 CLAUDE.md 声明
- Full 流程未经用户确认禁止写任何实现代码
- QA、Review、Doc Engineer 的执行范围由任务量级决定
