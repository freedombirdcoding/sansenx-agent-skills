# sansenx-agent-skills

Sansenx 自有 Agent Skills 分发仓库。每个子目录是一个独立的 Agent Skill，供 Claude Code、Codex、Cursor、Antigravity 等 AI 编码工具以用户级 Skill 方式安装使用。

## 已收录 Skills

| Skill | 说明 |
| --- | --- |
| [sansenx-deploy](sansenx-deploy/SKILL.md) | 将本地已编译服务正式部署到公网服务器：SSH 上传、40000–41000 端口分配、Docker 构建启动 `sansenx/<project_name>`、生成运维脚本。仅在用户显式要求部署时触发。 |

## 安装

```bash
./install.sh
```

脚本将仓库内的 Skill 以符号链接方式安装到以下用户级目录（更新仓库后无需重装，`git pull` 即可生效）：

- `~/.claude/skills`（Claude Code）
- `~/.agents/skills`（Codex / 通用 Agent 规范）
- `~/.cursor/skills`（Cursor）
- `~/.antigravity/skills`（Antigravity）

首次使用 `sansenx-deploy` 前需准备环境变量（首次触发部署时 Agent 也会引导填写）：

```bash
export SANSENX_DEPLOY_HOST="公网服务器 IP"
export SANSENX_DEPLOY_USER="个人非 root 登录账号"
export SANSENX_DEPLOY_SSH_KEY="本地 SSH 私钥路径"
export SANSENX_DEPLOY_PORT="50010"   # 可选，默认 50010
```

## 安全约定

- 仅 SSH 密钥认证，不使用密码，不以 root 登录。
- 部署目录固定为 `/data/apps/<project_name>`，Docker 镜像固定为 `sansenx/<project_name>`。
- 业务端口限定在 40000–41000；目标目录或端口被占用时先确认，不静默覆盖。

## 新增 Skill

1. 新建以 Skill 命名的目录，编写 `SKILL.md`（frontmatter 含中文 `description` 与 `disable-model-invocation: true`）。
2. 在 `install.sh` 中登记新的 Skill 目录。
3. 提交并推送；使用者 `git pull` 后即生效。
