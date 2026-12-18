#!/usr/bin/env bash
# start.sh — 启动服务
set -euo pipefail
cd "$(dirname "$0")"
source ./deploy.env

if [ "${MODE}" = "compose" ]; then
  docker compose -p "${PROJECT_NAME}" -f "${COMPOSE_FILE}" up -d
else
  docker start "${CONTAINER_NAME}" \
    || { echo "容器 ${CONTAINER_NAME} 不存在，请重新执行部署流程创建"; exit 1; }
fi

echo "✅ 服务已启动，端口 ${PORT}"
