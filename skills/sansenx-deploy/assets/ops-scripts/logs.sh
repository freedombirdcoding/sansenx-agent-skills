#!/usr/bin/env bash
# logs.sh — 查看服务日志（跟随模式，Ctrl+C 退出）
set -euo pipefail
cd "$(dirname "$0")"
source ./deploy.env

TAIL="${1:-100}"

if [ "${MODE}" = "compose" ]; then
  docker compose -p "${PROJECT_NAME}" -f "${COMPOSE_FILE}" logs -f --tail "${TAIL}"
else
  docker logs -f --tail "${TAIL}" "${CONTAINER_NAME}"
fi
