# 文档规范（编号 / 模板 / 索引 / 状态）

> 写 `docs/requirements/`、`docs/features/`、`docs/postmortem/` 文档前必读。

## 编号制度

所有文档必须有三位数字编号前缀：

| 目录 | 文件命名 | 标题格式 |
|------|---------|---------|
| `docs/requirements/` | `XXX-短名称.md` | `# REQ-XXX: 需求名称` |
| `docs/features/` | `XXX-短名称.md` | `# FEAT-XXX: 功能名称` |
| `docs/postmortem/` | `YYYY-MM-DD-slug.md` | `# 标题`（按日期而非编号） |

## 索引文件

每个文档目录下必须有 `README.md` 索引，包含：

- 状态说明表
- 文档列表（编号、名称、状态、文档链接）
- 分类（按模块分组）
- 依赖关系（如有）
- 更新记录

## 状态标识

| 状态 | 标识 | 说明 |
|------|------|------|
| 待评审 | 🔵 Draft | 初稿，待讨论确认 |
| 已确认 | 🟢 Ready | 已确认，可进入开发 |
| 进行中 | 🟡 In Progress | 正在开发中 |
| 已完成 | ✅ Done | 已上线（需添加完成日期） |
| 已搁置 | ⏸️ On Hold | 暂时搁置 |

## 需求文档：HTML 正文 + 本地摘要

需求正文写成 **HTML 页面**（技术实现文档），仓库里的 `docs/requirements/XXX-短名称.md` 只放摘要和关联。正文存放有两种方式，项目 CLAUDE.md 里写明用哪种：

| 方式 | 正文在哪 | 适合 |
|---|---|---|
| A. 发布 + 私有备份 | 用 claude.ai 的 Artifact 工具发布成网页（固定链接，可重复发布新版本），同一份 HTML 再传到**私有**对象存储备份；仓库只放摘要 | 用 claude.ai Artifact、需要把链接发给别人看 |
| B. 入库 | HTML 直接放 `docs/requirements/XXX-短名称-architecture.html`（有界面再加 `-design.html`），摘要链接本地文件 | 没有 Artifact 工具或对象存储；只有自己看 |

为什么 A 要备份：Artifact 是托管页面，链接失效或账号变化时正文会丢；仓库只放摘要，是为了避免 HTML 和 md 两份内容漂移。

### 写法（方式 A）

1. **正文**：按下方「正文要求」写 HTML，朴素浅色单主题（不做双主题和视觉花活）。源文件放不入库的工作目录（如会话 scratchpad），文件名 `REQ-XXX-短名称.html`，`<title>` 为 `REQ-XXX 需求名称`。可从 `~/.claude/skills/req-html/shell.html` 起步。
2. **发布**：用 Artifact 工具发布，拿到链接。之后修改都用同一个文件路径重发，链接不变。
3. **备份**：每次发布后把同一份 HTML 传到私有桶（同 key 覆盖），例如用 rclone：
   ```bash
   rclone copyto <html 路径> <REMOTE>:<PRIVATE_BUCKET>/requirements/REQ-XXX-短名称.html
   ```
   `<REMOTE>` / `<PRIVATE_BUCKET>` 由项目指定。必须是私有桶——不要用挂了公开域名 / CDN 的桶，需求里有未公开的设计。
4. **本地摘要**：写 `docs/requirements/XXX-短名称.md`（模板见下），并更新 `docs/requirements/README.md` 索引。
5. **改需求**：改 HTML → 重发 Artifact → 重新上传备份 → 同步本地摘要的「决策 / 状态 / 更新记录」。状态以本地摘要和索引为准。

读需求时先读本地摘要，再用 Artifact 工具读正文；读不到时从备份取：`rclone copyto <REMOTE>:<PRIVATE_BUCKET>/requirements/REQ-XXX-短名称.html <输出路径>`。

### 正文要求：技术实现文档（不是 md 套 HTML）

正文是**技术实现文档**，读完就能动手实现、能照着验收。不要把章节模板逐条转成 HTML 段落——那样读者拿到的仍是一份没有图、没有代码出处的清单。

**动笔前先读代码**：所有现状描述、改动点都要按实际代码核对，写 `file:line`。读的量大就派 Explore agent 先梳理调用点，再动笔。

必须包含（与 kickoff `plan.md` §6.5 架构文档同一标准）：

| 部分 | 写什么 |
|---|---|
| 头部 | 标题、状态、优先级；**本地摘要路径和备份 key**（如 `<PRIVATE_BUCKET>/requirements/REQ-XXX-短名称.html`）；一段话说清要解决什么、怎么解决、对客户端 / 用户的影响 |
| 现状 vs 目标架构 | 两张手写 SVG 图：要拆掉的问题（红）、新增（绿）、保留不变（灰虚线）；每张图下一段说明，带 `file:line` |
| 改动清单 | 表格：文件 / 新增·修改·删除 / 改什么 / 依据（`file:line`） |
| 数据模型 | 新增 / 变更的表与字段、索引、一行代表什么；migration 内容 |
| 接口契约 | 每个接口：方法路径、鉴权、请求体、响应体、错误码（含 SSOT 文案位置） |
| 关键流程 | 每条主要路径一张流程图或时序图；有开关时给「开关组合 → 行为」对照表 |
| 兼容与旧版 | 旧客户端 / 旧数据走哪条路径、为什么行为不变 |
| 迁移、上线、回滚 | 上线顺序、数据迁移、环境变量、回滚方式、删旧代码的时机 |
| 任务拆分 | 可独立交付的任务、依赖关系、每个任务覆盖哪些验收项 |
| 验收指南 | 按顺序「怎么操作 → 应该看到什么」，附核对用的 curl / SQL、要准备的账号 / 数据 |
| 不做的事 | 明确排除的范围，避免实现时扩散 |
| 更新记录 | 日期 + 变更 |

画法：手写内嵌 SVG，不用 Mermaid（Artifact 里渲染不稳，常卡在加载）；无脚本；浅色单主题；图宽 > 屏宽时放进可横向滚动的容器。发布前截图看一次，查标签重叠和文字溢出。

### 本地摘要模板

完整示例见本仓库 `examples/favorites/docs/requirements/012-favorites.md`。

```markdown
# REQ-XXX: 需求名称

> 状态：🔵 Draft | 优先级：P1 | 创建日期：YYYY-MM-DD
> 正文：<Artifact 链接，或本地 HTML 路径>
> 备份：`<PRIVATE_BUCKET>/requirements/REQ-XXX-短名称.html`（方式 B 删掉这行）

## 摘要
（5–10 行：要解决什么、怎么解决、不做什么）

## 关键决策
| # | 决策 | 理由 |

## 关联
- 代码：主要文件 / 模块
- 文档：相关 REQ / FEAT / postmortem
- PR / 发布记录

## 更新记录
| 日期 | 变更 |
```

## 功能文档模板

```markdown
# FEAT-XXX: 功能名称

> 状态：✅ Done | 创建日期：YYYY-MM-DD | 完成日期：YYYY-MM-DD

---

## 1. 功能概述
## 2. 用户流程
## 3. 技术实现
## 4. 注意事项
## 5. 相关需求
## 6. 更新记录
```
