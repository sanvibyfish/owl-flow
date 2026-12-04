# owl-flow 安装步骤（写给执行安装的 agent）

你是用户的 coding agent（Claude Code），用户让你安装 owl-flow。按下面的步骤做，全程用用户的语言汇报。

**硬规则**
- 覆盖、合并或删除用户已有的文件之前，先把改动给用户看，得到同意再动手。
- 改 `~/.claude/settings.json` 之前先备份，只追加，不删除用户已有的配置。
- 不替用户安装外部 CLI、不配置任何密钥；缺什么就在最后的报告里列出来。
- 某一步失败就停下，把报错原文给用户，不要绕过。

## 1. 取得仓库

```bash
OWL=~/.owl-flow
if [ -d "$OWL/.git" ]; then git -C "$OWL" pull --ff-only; else git clone https://github.com/sanvibyfish/owl-flow.git "$OWL"; fi
cd "$OWL"
```

用户已经把仓库 clone 到别处、并且你就在仓库目录里时，直接用当前目录。

## 2. 检查环境

逐条跑，记下结果，最后一起汇报：

```bash
git --version
gh --version            # 开 PR 用；没有只影响开 PR
command -v codex pi agy # 外部审查 / 低成本实现 CLI，有几个算几个
ls ~/.claude 2>/dev/null
```

再确认 Claude Code 里装没装 pr-review-toolkit 插件（`code-reviewer` / `silent-failure-hunter` / `code-simplifier` 三个 agent）。没装不阻塞安装，`/cross-review` 会少这三路。

## 3. 预演并处理冲突

```bash
./install.sh --dry-run
```

- **退出码 0**：没有冲突，跳到第 4 步。
- **退出码 1，列出了已存在的文件**：说明用户已有同名文件。对每个文件，用 `diff` 比较用户的版本和仓库里 `claude/` 下的版本，把差异摘要给用户看，然后让用户从下面两种处理里选一种：
  - **装新版，再把原有内容合并回去**（推荐）：运行 `./install.sh --backup`。脚本会把旧文件改名为 `<文件>.bak-owlflow-<时间戳>`，再装入新版。然后在第 6 步合并。
  - **不装**：停下，告诉用户可以先手动处理冲突，再重新安装。

## 4. 安装文件

```bash
./install.sh            # 有冲突且用户选了备份时用 ./install.sh --backup
```

脚本把 `claude/` 下的文件复制到 `~/.claude/` 的对应位置，把 `templates/CLAUDE.project.md` 复制到 `~/.claude/templates/`，并把装好的文件清单写到 `~/.claude/.owl-flow-manifest`。

## 5. 注册 SessionStart hook

把 `templates/settings.hook.json` 里的那一项合并进 `~/.claude/settings.json` 的 `hooks.SessionStart` 数组。

1. 先备份：`cp ~/.claude/settings.json ~/.claude/settings.json.bak-owlflow-$(date +%Y%m%d%H%M%S)`（文件不存在就跳过备份，新建一个只含这段 hook 的文件）。
2. 用 `jq` 或 `python3` 读写 JSON，不要用文本替换。规则：
   - `hooks.SessionStart` 不存在就新建数组；存在就**追加**这一项。
   - 数组里已经有 `command` 为 `~/.claude/hooks/session-handoff.sh` 的项，就不重复添加。
   - 其他字段一律不动。
3. 把合并前后的 diff 给用户看。

## 6. 合并用户原有内容（只在第 3 步选了备份时做）

对每个 `*.bak-owlflow-*` 文件：

- **`~/.claude/CLAUDE.md`**：读旧文件，把新版里没有的个人规则（偏好、语言、项目习惯）列出来，提议追加到新文件末尾的「我的补充规则」一节。和新版规则冲突的条目单独列出来，让用户逐条决定。用户确认后再写入。
- **其他文件**（同名命令、skill、hook）：说明新旧两版各自的用途。用户想保留旧版的，就把旧版改成另一个名字留着（比如 `commands/kickoff-old.md`），不要把两份内容拼在一起。

备份文件保留，不要删，告诉用户它们在哪里。

## 7. 配置模型

打开 `~/.claude/kickoff/roles.md`，顶部的「模型与工具配置」表是唯一需要配模型的地方。

- 第 2 步里没找到的 CLI，把对应那一行的「默认」列改为 `未配置（缺 <CLI 名>）`。
- 用户手里有别的外部模型 CLI，问用户要不要换进表里。
- 有 CLI 的行，模型名保持默认，除非用户指定。
- 同步修改 `~/.claude/commands/cross-review.md` 和 `~/.claude/kickoff/dev.md` 里命令示例的模型参数，让它们和表一致。

## 8. 验证

```bash
bash -n ~/.claude/hooks/session-handoff.sh ~/.claude/kickoff/scripts/smell-scan.sh
T=$(mktemp -d) && mkdir -p "$T/docs" && echo "测试交接：验证 owl-flow hook" > "$T/docs/HANDOFF.md" \
  && CLAUDE_PROJECT_DIR="$T" ~/.claude/hooks/session-handoff.sh; rm -rf "$T"
```

hook 的输出应该包含「【交接包】」和那句测试文字。

然后告诉用户：重启 Claude Code，输入 `/` 后应能看到 `kickoff`、`cross-review`、`handoff`、`postmortem`、`init-project`、`req-html`。

## 9. 向用户汇报

用一张短表汇报：
- 装了哪些文件；备份在哪里。
- settings.json 改了什么。
- 已经可用的部分：第 1–2 级只依赖 Claude Code，装完就能用。
- 还缺什么，缺了会少哪一路：外部审查 CLI、pr-review-toolkit、浏览器或设备自动化工具。

最后建议下一步：在一个现有项目里运行 `/init-project`，生成项目 CLAUDE.md，再用一个小需求跑一次 Standard。

## 卸载

```bash
xargs rm -f < ~/.claude/.owl-flow-manifest && rm ~/.claude/.owl-flow-manifest
```

再从 `~/.claude/settings.json` 里删掉 `session-handoff.sh` 那一项。删之前先给用户看要删哪些文件。用户有 `*.bak-owlflow-*` 备份的话，问用户要不要改回原名。
