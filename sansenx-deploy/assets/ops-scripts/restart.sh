#!/usr/bin/env bash
# restart.sh — 重启服务
set -euo pipefail
cd "$(dirname "$0")"
source ./deploy.env

if [ "${MODE}" = "compose" ]; then
  docker compose -p "${PROJECT_NAME}" -f "${COMPOSE_FILE}" restart
else
  docker restart "${CONTAINER_NAME}"
fi

echo "✅ 服务已重启，端口 ${PORT}"
