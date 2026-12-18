#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_NAME="sansenx-deploy"
SKILL_SRC="${REPO_ROOT}/${SKILL_NAME}"

if [ ! -d "${SKILL_SRC}" ]; then
  echo "❌ 未找到 Skill 目录: ${SKILL_SRC}"
  exit 1
fi

# 确保 scripts 下的脚本有可执行权限
if [ -d "${SKILL_SRC}/scripts" ]; then
  chmod +x "${SKILL_SRC}/scripts/"*.sh 2>/dev/null || true
fi

# 目标 Agent 用户级 Skills 目录清单
TARGET_DIRS=(
  "${HOME}/.claude/skills"       # Claude Code
  "${HOME}/.agents/skills"       # Codex / 通用 Agent 规范目录
  "${HOME}/.cursor/skills"       # Cursor
  "${HOME}/.antigravity/skills"  # Antigravity
)

echo "🚀 开始安装 ${SKILL_NAME} ..."
for base_dir in "${TARGET_DIRS[@]}"; do
  mkdir -p "${base_dir}"
  target="${base_dir}/${SKILL_NAME}"

  if [ -L "${target}" ] || [ -e "${target}" ]; then
    rm -rf "${target}"
  fi

  ln -s "${SKILL_SRC}" "${target}"
  echo "  ✅ 已链接: ${target} -> ${SKILL_SRC}"
done

echo ""
echo "🎉 安装完成！以后更新只需在仓库目录执行: git pull"
echo ""

# 检查环境变量是否已配置（仅提示，不中断）
MISSING=0
for var in SANSENX_DEPLOY_HOST SANSENX_DEPLOY_USER SANSENX_DEPLOY_SSH_KEY; do
  if [ -z "${!var:-}" ]; then
    MISSING=1
  fi
done

if [ "${MISSING}" -eq 1 ]; then
  echo "ℹ️  检测到以下环境变量尚未设置（可现在配置，或首次触发部署时按 Agent 提示填入）："
  echo "    - SANSENX_DEPLOY_HOST     (公网服务器 IP)"
  echo "    - SANSENX_DEPLOY_USER     (个人非 root 登录账号)"
  echo "    - SANSENX_DEPLOY_SSH_KEY  (本地 SSH 私钥路径)"
  echo "    - SANSENX_DEPLOY_PORT     (可选，默认 50010)"
else
  echo "✅ 检测到 SANSENX_DEPLOY_* 环境变量已就绪。"
fi