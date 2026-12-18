#!/usr/bin/env bash
# stop.sh — 停止服务（保留容器与数据，禁止 down -v）
set -euo pipefail
cd "$(dirname "$0")"
source ./deploy.env

if [ "${MODE}" = "compose" ]; then
  # 只 stop 不 down：down -v 会删除 named volume，属红线禁止操作
  docker compose -p "${PROJECT_NAME}" -f "${COMPOSE_FILE}" stop
else
  docker stop "${CONTAINER_NAME}"
fi

echo "✅ 服务已停止（容器与数据已保留）"
