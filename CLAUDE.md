# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 仓库用途

本仓库是 Sansenx 自有 Agent Skills 的分发仓库（非应用程序代码库）。Skill 统一放在 `skills/<name>/` 下，每个子目录是一个独立的 Agent Skill，核心是其中的 `SKILL.md`（YAML frontmatter + Markdown 指令）。仓库没有构建、测试、Lint 流程。

## 分发渠道

同一个仓库通过三种机制分发，新增 Skill 后无需改动分发层（`plugin.json` 的 `skills` 数组除外）：

1. **skills.sh 通用安装器**（任何 agent）：`npx skills add freedombirdcoding/sansenx-agent-skills --skill <name>`。CLI 自动发现 `skills/` 下的 SKILL.md。
2. **Claude Code 插件**：`.claude-plugin/marketplace.json` 把仓库本身声明为插件市场，`plugin.json` 登记插件与 skill 路径。用户 `claude plugin marketplace add freedombirdcoding/sansenx-agent-skills` 后 `claude plugin install sansenx-skills@sansenx`，自动更新。
3. **git 直接引用**（如 Gemini CLI）：按 git URL + 路径复制。

## 新增 Skill 检查单

- 在 `skills/<name>/` 下创建 `SKILL.md`（目录名即 Skill 名）。
- 在 `.claude-plugin/plugin.json` 的 `skills` 数组中登记路径，并按需在 `marketplace.json`/`plugin.json` 中递增 `version`。
- **同步清单双副本**（见下节）。
- 必要时打 git tag（如 `v1.1.0`），供使用者锁定版本。

## 清单双副本同步规则

插件市场清单存在两份**必须保持字节一致**的副本：

- `.claude-plugin/marketplace.json` —— Claude Code 与 Copilot 读取
- `.agents/plugins/marketplace.json` —— Codex 官方路径（存在时 Codex 优先读它，不读 `.claude-plugin/` 回退）

任何涉及 `marketplace.json` 的修改（发布新版本递增 `version`、`plugins` 数组增删插件、改描述或 owner 信息）都要**同时修改两份**；只改一份的后果是 Claude Code 和 Codex 看到的插件版本/内容不一致。

同步操作：改完任意一份后直接复制覆盖另一份，然后校验：

```bash
cp .claude-plugin/marketplace.json .agents/plugins/marketplace.json
git diff --no-index --stat .claude-plugin/marketplace.json .agents/plugins/marketplace.json   # 无输出即一致
```

`plugin.json` 只有 `.claude-plugin/` 一份，无需复制（Codex 也直接读该路径）。

**为什么用复制而不是 symlink**：Windows 上 git 对 symlink 支持不可靠，且部分工具从 git 托管内容直接读取，副本是最兼容的形式。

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
