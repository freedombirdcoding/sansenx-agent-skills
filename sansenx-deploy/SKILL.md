---
name: sansenx-deploy
description: 仅在用户明确要求将本地已编译服务正式部署到公网服务器时使用（执行 SSH 上传、40000-41000 端口分配、Docker 启动 sansenx/<project_name> 及生成运维脚本）。严禁在讨论方案、编写配置或排查代码时自动触发。
disable-model-invocation: true
---

# Sansenx 公网服务部署 Skill

## 1. 环境变量检查与首次配置
在连接服务器前，检查以下环境变量是否已设置：
- `SANSENX_DEPLOY_HOST`（公网 IP）
- `SANSENX_DEPLOY_USER`（个人非 root 账号）
- `SANSENX_DEPLOY_SSH_KEY`（本地私钥路径）
- `SANSENX_DEPLOY_PORT`（可选，默认 `50010`）

若任一必填项为空或私钥文件不存在：
1. 暂停部署，向用户索要：**真实服务器 IP**、**本地 SSH 密钥路径**、**登录账号名称**（以及可选端口，默认 `50010`）。
2. 校验本地私钥文件存在后，将 `export SANSENX_DEPLOY_...="..."` 追加写入当前用户的 Shell 配置文件（`~/.zshrc` 或 `~/.bashrc`），并在当前执行环境中生效。

## 2. 约束红线
- 仅使用 `SANSENX_DEPLOY_SSH_KEY` 进行 SSH 密钥认证，不使用密码，不以 `root` 直接登录。
- 部署目录固定为 `/data/apps/<project_name>`，Docker 镜像名固定为 `sansenx/<project_name>`。
- 业务端口必须在 `40000` - `41000` 内选择未被占用的端口，禁止占用范围外端口或强杀无关进程。
- 若目标目录或端口已被其他活跃服务占用，先向用户确认，禁止静默覆盖。

## 3. 执行步骤
1. 确认本地编译产物已就绪。
2. 检查并补全 `SANSENX_DEPLOY_*` 环境变量。
3. 在公网服务器 `40000` - `41000` 中筛选空闲端口，并校验无冲突。
4. 上传/同步本地编译产物至 `/data/apps/<project_name>`。
5. 构建镜像 `sansenx/<project_name>` 并启动容器，完成端口与健康状态检查；失败则输出错误并清理失败残留。
6. 在 `/data/apps/<project_name>` 下生成运维脚本（启停、重启、日志、状态）与服务使用说明，便于后续 CI/CD 接入。