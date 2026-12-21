---
name: sansenx-deploy
description: 仅在用户明确要求将本地已编译服务正式部署到公网服务器时使用（执行 SSH 上传、40000-41000 端口分配、Docker 启动 sansenx/<project_name> 及生成运维脚本）。严禁在讨论方案、编写配置或排查代码时自动触发。
disable-model-invocation: true
---

# Sansenx 公网服务部署 Skill

本 Skill 操作的是生产服务器，误操作的代价是真实的服务中断。因此所有步骤的设计原则是：**先确认、再执行；可推断的不问、不可推断的不猜；破坏性操作前必有检查点**。

## 捆绑资源

- `scripts/find_free_port.sh`：在服务器上执行，筛选 40000-41000 内的空闲 TCP 端口（第 3 节）。
- `assets/ops-scripts/`：运维脚本模板（`start/stop/restart/logs/status.sh`）与 `deploy.env.example` 状态文件模板。两种启动模式已内置，部署时原样复制并 chmod +x，不要手写（第 7 节第 8 步）。部署账号无 docker API 权限时以 `sudo ./xxx.sh` 调用侧提权，不改写脚本内容。

## 1. 参数确认（最先执行）

部署前必须明确以下参数，来源顺序为：用户本轮消息 → 项目内可验证的事实（目录名、Dockerfile、编译产物）→ 向用户询问。禁止在参数缺失时靠猜测继续执行。

- `project_name`：项目标识，决定部署目录与镜像名。可从项目根目录名推断，但推断结果必须向用户复述确认一次。
- `artifact_path`：本地编译产物路径（如 `dist/`、`target/*.jar`、`bin/app`）。先检查路径存在且非空，不存在则请用户先完成构建。
- `artifact_type`：产物形态（静态文件 / JAR / 二进制 / Node 服务 / Python 服务等），决定镜像构建方式（见第 5 步）。
- `port`：业务端口。优先从服务器上的部署状态文件复用历史端口（见第 3 步）；仅首次部署才新分配。
- `health_path`：健康检查 HTTP 路径（可选）。用户未提供时只做 TCP 探活，不猜测路径。
- `deps`：服务启动所依赖的中间件（MySQL/Redis 等）来源，三选一——**服务器已有**（连接现有实例）/ **随本次部署拉起**（compose 模式一并编排）/ **无依赖**。用户未说明时必须询问，禁止假设；判定结果影响连接配置与启动编排方式。

## 2. 环境变量检查与首次配置

连接服务器前，检查以下环境变量是否已设置：

- `SANSENX_DEPLOY_HOST`（公网 IP）
- `SANSENX_DEPLOY_USER`（个人非 root 账号）
- `SANSENX_DEPLOY_SSH_KEY`（本地私钥路径）
- `SANSENX_DEPLOY_PORT`（可选，SSH 端口，默认 `50010`）

若任一必填项为空或私钥文件不存在：
1. 暂停部署，向用户索要：**真实服务器 IP**、**本地 SSH 密钥路径**、**登录账号名称**（以及可选端口，默认 `50010`）。
2. 校验本地私钥文件存在后，先在当前执行环境中 `export` 使其生效，随后**询问用户是否持久化**：向用户展示将要追加的确切内容（如 `export SANSENX_DEPLOY_HOST="x.x.x.x"`），经用户同意才追加写入 Shell 配置文件（`~/.zshrc` 或 `~/.bashrc`；Windows Git Bash 环境写 `~/.bashrc`）。写入前先检查文件中是否已存在同名变量，已存在则跳过，避免重复追加。用户拒绝持久化时，仅本次会话内生效，下次部署重新询问——不要视为障碍，这是用户的正当选择。

## 3. 端口分配与状态持久化

端口一旦分配，重部署必须复用同一端口——外部依赖（防火墙规则、安全组、监控、客户端配置）都锚定在这个端口上，端口漂移会让它们全部失效。因此：

- 每次部署读取服务器上的 `/data/apps/<project_name>/deploy.env`；其中 `PORT=` 即历史端口，存在就直接复用，不重新扫描。
- 仅当 `deploy.env` 不存在（首次部署）或用户明确要求换端口时，才用本 Skill 自带的 `scripts/find_free_port.sh`（在服务器上执行）在 `40000-41000` 内筛选空闲端口，并写入 `deploy.env`。
- `deploy.env` 的字段以本 Skill 的 `assets/ops-scripts/deploy.env.example` 为准，至少记录：`MODE`（docker-run 或 compose）、`PROJECT_NAME`、`CONTAINER_NAME`、`COMPOSE_FILE`（compose 模式）、`PORT`、`IMAGE_TAG`（当前镜像 tag）、`DEPLOYED_AT`（部署时间）。运维脚本依赖这些字段，缺字段会导致脚本失效。
- 新端口分配后，提醒用户检查云服务商**安全组/防火墙**是否已放行该端口——容器内端口通不等于公网可达，这是"部署成功但访问不通"的最常见原因。

## 4. 约束红线

- 仅使用 `SANSENX_DEPLOY_SSH_KEY` 进行 SSH 密钥认证，不使用密码，不以 `root` 直接登录。
- 部署目录固定为 `/data/apps/<project_name>`，镜像名固定为 `sansenx/<project_name>`，容器名固定为 `sansenx-<project_name>`。
- 业务端口必须在 `40000-41000` 内选择未被占用的端口，禁止占用范围外端口或强杀无关进程。
- 若目标目录或端口已被其他活跃服务占用，先向用户确认，禁止静默覆盖。
- **数据只增不删**：容器挂载的数据目录、named volume、`deploy.env` 一律不得删除或覆盖。清理残留仅限旧镜像、已退出的旧容器本体，禁止 `docker volume rm`、禁止对数据目录执行 `rm -rf`。

## 5. 镜像构建约定

构建发生在**服务器上**，不是本地——用户本地只需产出编译产物，不要求安装 Docker。流程为：本地上传产物 + Dockerfile → 服务器 `docker build`。

按以下优先级确定 Dockerfile 来源：

1. **项目内有 Dockerfile** → 随产物一同上传，直接使用。
2. **无 Dockerfile** → 根据 `artifact_type` 生成最小化 Dockerfile（静态文件用 `nginx:alpine`，JAR 用 `eclipse-temurin:21-jre`，其余按产物类型选择官方运行时基础镜像），生成后向用户展示再随产物上传。

上传方式：产物目录（含 Dockerfile）通过 `scp`/`rsync` 上传至服务器部署目录的 `build/` 子目录，然后在服务器上执行 `docker build`。产物体积大时先本地打包成 tar 再上传解压，减少连接开销。

镜像打双 tag：`sansenx/<project_name>:<时间戳>` 和 `sansenx/<project_name>:latest`。时间戳 tag 是回滚的依据，禁止只打 `latest`。

## 6. 启动方式：docker run 或 docker compose

两种方式二选一，判定标准：

- 项目自带 `docker-compose.yml` / `compose.yaml`，或服务包含多个容器（如应用 + 数据库）→ 用 `docker compose -p <project_name> up -d`。`-p` 指定项目名，保证容器命名仍落在 `sansenx-<project_name>` 约定下。
- 单容器简单服务 → 按第 7 节的 `docker run` 流程执行。

compose 模式下的特殊约定：

- **端口适配**：compose 文件中的宿主端口必须落在 `40000-41000` 且与 `deploy.env` 一致。用变量占位（`ports: ["${APP_PORT}:8080"]`），实际值写入 compose 同目录的 `.env`（与 `deploy.env` 保持同步），不要直接改写用户项目里的 compose 文件。
- **重部署**：上传后 `docker compose up -d` 只重建有变化的容器，无需手工停旧启新。
- **回滚**：将 `.env` 中镜像 tag 切回上一个时间戳 tag 后再次 `up -d`。compose 模式没有 `-old` 容器保障，第 5 节的时间戳 tag 在此模式下不可省略。
- **红线强化**：禁止 `docker compose down -v`——`-v` 会连 named volume 一起删除，是本 Skill 范围内最危险的单条命令。停止服务用 `docker compose stop`。

## 7. 执行步骤

1. 确认第 1 节参数齐备，本地编译产物已就绪；按第 6 节确定启动方式。
2. 检查并补全 `SANSENX_DEPLOY_*` 环境变量。
3. 读取或分配端口（第 3 节），校验无冲突。
4. **部署计划确认（dry-run）**：在执行任何写操作（上传、构建、启停容器）之前，向用户输出完整计划——参数、端口、部署目录、容器名、镜像 tag、将执行的关键命令——并等待确认。红线场景（目录/端口被占用、需生成 Dockerfile、需删除旧容器）必须在此环节明确列出。用户确认后才进入下一步。
5. 上传产物（含 Dockerfile，compose 模式连同 compose 文件与 `.env`）至服务器 `build/` 子目录，在服务器上执行 `docker build` 构建双 tag 镜像（第 5 节）。
6. **重部署语义**（仅 docker run 模式；compose 模式按第 6 节约定执行。以下顺序不可调整）：
   - 若旧容器存在：`docker stop` 旧容器（**不要** `docker rm`，此时它还是回滚保障），重命名为 `sansenx-<project_name>-old`。
   - 启动新容器：`docker run -d --name sansenx-<project_name> -p <port>:<port> --restart unless-stopped ...`，数据卷挂载与旧容器保持一致。
   - 健康检查通过后，再 `docker rm` 旧容器并清理更早的时间戳镜像（保留最近 2 个，供手动回滚）。部署前先在服务器上执行 `df -h` 检查磁盘余量，确保足以容纳新镜像与构建过程；余量不足时向用户说明并确认处理方式后再继续。
7. **健康检查**：`health_path` 已知时 `curl -fsS -m 5 http://127.0.0.1:<port><health_path>`，重试 6 次、间隔 5 秒；未知时用 TCP 探活（`nc -z` 或 `/dev/tcp`）替代。失败则执行回滚：`docker stop` 新容器 → `docker start sansenx-<project_name>-old` → 向用户报告错误日志（`docker logs --tail 50`），保留现场待排查，不要继续清理。
   - **外网侧验证与访问入口报告**：健康检查通过后，从本地环境执行一次 `curl -fsS -m 5 http://<公网IP>:<端口>[<health_path>]` 确认公网可达，再向用户报告访问入口 `http://<公网IP>:<端口>`；若外网验证失败而服务器内探活正常，提示检查云安全组/防火墙放行情况（第 3 节），不要在未验证前声称"可访问"。
8. 部署成功后：按 `assets/ops-scripts/deploy.env.example` 填写并更新 `deploy.env`，将本 Skill 的 `assets/ops-scripts/` 下的脚本模板（`start.sh` / `stop.sh` / `restart.sh` / `logs.sh` / `status.sh`，docker-run 与 compose 两种模式已内置，从 `deploy.env` 读取配置）原样复制到 `/data/apps/<project_name>/`，`chmod +x` 后逐一试运行 `status.sh` 验证可用，再附一份简要服务使用说明，便于后续 CI/CD 接入。不要手写这些脚本——模板已覆盖两种模式，手写会引入不一致。运维脚本不得内嵌密钥，服务所需环境变量通过 `env_file` 挂载，且该文件不进入镜像。
   - **权限适配约定**：脚本必须与模板保持字节一致，禁止因权限问题在脚本内部改写命令（如把 `docker` 改成 `sudo docker`）。若部署账号无 docker API 权限（不在 docker 组），统一在调用侧以 `sudo ./xxx.sh` 提权——前提是该账号具备免密 sudo，部署前先验证（`sudo -n true`）；验证不通过时向用户说明并请其选择处理方式。服务使用说明中须注明实际调用方式，避免使用者误判是否需要提权。
