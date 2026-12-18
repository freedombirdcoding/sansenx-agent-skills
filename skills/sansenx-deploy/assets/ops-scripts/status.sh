#!/usr/bin/env bash
# status.sh — 查看服务状态与端口探活
set -euo pipefail
cd "$(dirname "$0")"
source ./deploy.env

echo "=== 容器状态 ==="
if [ "${MODE}" = "compose" ]; then
  docker compose -p "${PROJECT_NAME}" -f "${COMPOSE_FILE}" ps
else
  docker ps -a --filter "name=^/${CONTAINER_NAME}$" --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
fi

echo "=== 端口探活 (${PORT}) ==="
if (echo > /dev/tcp/127.0.0.1/"${PORT}") >/dev/null 2>&1; then
  echo "✅ 端口 ${PORT} 可连通"
else
  echo "❌ 端口 ${PORT} 不可连通（若容器未运行，尝试 ./start.sh）"
fi
