# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 仓库用途

本仓库是 Sansenx 自有 Agent Skills 的分发仓库（非应用程序代码库）。每个子目录是一个独立的 Agent Skill，核心是其中的 `SKILL.md`（YAML frontmatter + Markdown 指令）。仓库没有构建、测试、Lint 流程；`install.sh` 是唯一可执行入口。

## 安装命令

```bash
./install.sh   # 将仓库内所有 Skill 以符号链接方式安装到各 Agent 的用户级 skills 目录
```

安装目标是 `$HOME/.claude/skills`、`$HOME/.agents/skills`、`$HOME/.cursor/skills`、`$HOME/.antigravity/skills`，均为指向仓库目录的 symlink，因此更新只需 `git pull`，无需重跑安装脚本（除非新增 Skill 目录）。

新增 Skill 时需要同步修改 `install.sh`：脚本目前硬编码了单个 `SKILL_NAME="sansenx-deploy"`，并未自动遍历仓库中的所有 Skill 目录。

## Skill 结构约定

- 每个 Skill 一个目录，目录名即 Skill 名，内含 `SKILL.md`。
- `SKILL.md` 的 frontmatter 中 `description` 用中文描述严格触发条件，且使用 `disable-model-invocation: true` —— Skill 只在用户显式要求时执行，禁止模型在讨论方案、写配置或排查代码时自动触发。新建 Skill 应保持这一风格。
- Skill 正文用中文编写，包含：环境变量检查/首次配置、约束红线（安全边界）、分步执行流程。`sansenx-deploy` 涉及 SSH 部署等敏感操作，修改时不要放宽其红线条款（仅密钥认证、非 root 登录、端口限定 40000–41000、禁止静默覆盖已有服务）。

## 部署 Skill 的运行时约定

`sansenx-deploy` 依赖以下环境变量（首次触发时由 Agent 向用户索取并写入 Shell 配置文件，而非硬编码在仓库中）：

- `SANSENX_DEPLOY_HOST`（公网 IP）
- `SANSENX_DEPLOY_USER`（非 root 账号）
- `SANSENX_DEPLOY_SSH_KEY`（本地私钥路径）
- `SANSENX_DEPLOY_PORT`（可选，默认 50010）

部署目标固定为服务器上的 `/data/apps/<project_name>`，镜像名固定为 `sansenx/<project_name>`。


## 提交规范(Conventional Commits)

**强制使用 Conventional Commits**——所有 commit 必须为 `<type>(<scope>): <subject>` 格式,不符合的不提交。

- **type 白名单(11 种,之外不合法)**:`feat` 新功能 / `fix` 修 bug / `docs` 仅文档 / `refactor` 重构不改行为 / `perf` 可量化性能 / `test` 仅测试 / `chore` 工程杂务 / `build` 构建系统或依赖 / `ci` CI 配置 / `style` 纯格式 / `revert` 回滚。
- **subject**:中文,祈使句,末尾无句号,≤50 字符;scope 可选用名词包裹,如 `fix(archive)`。
- **body 何时写**:subject 自解释就不写 body;只在讲不清"为什么"时写(bug 根因、refactor 动机、不兼容变更的迁移路径),且解释"为什么"而非"做了什么",与 subject 空一行。
- **footer**:关联 issue 用 `Closes #123`;不兼容变更在 `type!:` 后必须写 `BREAKING CHANGE:` 说明影响与迁移方式。
- **拆分原则**:文档与代码变更拆成独立 commit;`feat/fix/perf` 才进 CHANGELOG。
- 禁止 `add new feature`、`update` 这类无 type 或弱 type 的 message;`--no-verify` 仅限紧急 hotfix。
- **示例**:`feat(cron): 新增anchored代币定时任务`、`fix(archive): 修复案卷详情会话状态依赖`、`docs: 更正环境安全等级`。
- **详细参考**:11 种 type 逐项正反例与决策树见 `docs/commit-types.md`;hook 强制校验方案(脚手架,未启用)见 `docs/commit-msg-hook.md`;模板见 `.gitmessage.txt`。

## 其他

- `.gitignore` 是通用 Python 模板，与仓库实际内容（纯 Markdown + Shell）无强关联；保持 `.env`、密钥类文件被忽略即可。
- 仓库文档与 Skill 内容均面向中文使用者，新内容请用中文撰写。
