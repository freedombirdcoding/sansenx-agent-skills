# sansenx-agent-skills

Sansenx 自有 Agent Skills 分发仓库。Skill 统一放在 `skills/` 下，遵循 [Agent Skills 开放标准](https://agentskills.io)（`SKILL.md` + frontmatter），供 Claude Code、Codex、Cursor、Gemini CLI、Google Antigravity 等 AI 编码工具安装使用。

## 已收录 Skills

| Skill | 说明 |
| --- | --- |
| [sansenx-deploy](skills/sansenx-deploy/SKILL.md) | 将本地已编译服务正式部署到公网服务器：SSH 上传、40000–41000 端口分配、服务器端 Docker/Compose 构建启动、生成运维脚本。仅在用户显式要求部署时触发。 |

## 安装

**方式一：skills.sh 通用安装器**（适用于任何 agent，需 Node ≥ 22.20）

```bash
npx skills add freedombirdcoding/sansenx-agent-skills --skill sansenx-deploy
```

默认安装到当前项目，`-g` 安装到用户级，`-a <agent>` 指定目标 agent。更新：`npx skills@latest update`。

> **Google Antigravity**：读取标准的 `.agents/skills/`（项目级）与 `~/.agents/skills/`（用户级）目录，`npx skills` 的默认安装位置即被识别，无需额外配置；安装后在输入框输入 `/sansenx-deploy` 显式调用。

**方式二：Claude Code 插件**（自动更新）

```bash
claude plugin marketplace add freedombirdcoding/sansenx-agent-skills
claude plugin install sansenx-skills@sansenx
```

> 两种方式二选一即可，都装会重复。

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
- 部署写操作前先输出部署计划，经确认后执行；数据卷只增不删。

## 新增 Skill

1. 在 `skills/<name>/` 下创建 `SKILL.md`（frontmatter 含中文 `description` 与 `disable-model-invocation: true`）。
2. 在 `.claude-plugin/plugin.json` 的 `skills` 数组登记路径，按需递增版本号。
3. 提交并推送，必要时打 git tag（如 `v1.0.0`）供使用者锁版本。
