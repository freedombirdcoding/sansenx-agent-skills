#!/usr/bin/env bash
# find_free_port.sh — 在 40000-41000 范围内寻找未被占用的 TCP 端口
# 用法: ./find_free_port.sh [起始端口，默认 40000]
# 在服务器上执行，输出第一个空闲端口；找不到则报错退出。
set -euo pipefail

START="${1:-40000}"
END=41000

if ! command -v ss >/dev/null 2>&1; then
  echo "错误: 需要 ss 命令（iproute2）" >&2
  exit 1
fi

for ((p = START; p <= END; p++)); do
  if ! ss -tlnH "sport = :${p}" | grep -q .; then
    echo "${p}"
    exit 0
  fi
done

echo "错误: ${START}-${END} 范围内无空闲端口" >&2
exit 1
