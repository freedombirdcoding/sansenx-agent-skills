# commit-msg hook 配置说明

本文档记录本仓库启用 Conventional Commits 格式校验的完整方案：脚本、注册步骤、验证方法、行为对照、紧急绕过。

> 本文档**只做说明**，不强制落地。是否启用、何时启用由维护者自行决定。文档保留作为后续实验的脚手架。

## 背景

仓库已通过 [`.gitmessage.txt`](../.gitmessage.txt) 落地 Conventional Commits 模板与 type 白名单，并由 [CLAUDE.md](../CLAUDE.md) 第 96-107 行约定格式。但**模板只起提示作用**——`git commit -m "..."` 直接传 message，git 不会读模板，也不会校验格式。

要真正卡死格式，需要在 `commit-msg` git hook 里做正则校验。

## 目标

让所有 `git commit`（无论是否带 `-m`）在落地前都过一遍格式校验，**不通过则直接拒收**，CI / Jenkinsfile 端再做一次兜底。

## 钩子脚本

新建 `scripts/hooks/commit-msg`（仓库根下，目录可任意）：

```bash
#!/usr/bin/env bash
# commit-msg 钩子：强制 Conventional Commits 格式
# 注册：git config core.hooksPath scripts/hooks   （一次性）

set -euo pipefail

MSG_FILE="$1"
# 剥离 git 自动加的注释行（# 开头）和空行
MSG=$(sed -e 's/^#.*$//' -e '/^[[:space:]]*$/d' "$MSG_FILE" | sed -e '/./,$!d' | sed -e :a -e '/^$/N;/\n$/ba')

# 空 message 直接拒（防 `git commit` 留空退出编辑器）
if [[ -z "$MSG" ]]; then
  echo "❌ commit message 为空"
  exit 1
fi

# 取第一行作为 subject
SUBJECT=$(echo "$MSG" | head -n1)

# merge / revert commit 自动放行（git 默认不跑此钩子，这里兜底）
if [[ "$SUBJECT" =~ ^Merge\ |^Revert\  ]]; then
  exit 0
fi

# 主体正则：<type>[(scope)][!]: <subject>
# type 取自 CC 标准 11 种
PATTERN='^(feat|fix|docs|refactor|perf|test|chore|build|ci|style|revert)(\([^)]+\))?!?: .+$'

if [[ ! "$SUBJECT" =~ $PATTERN ]]; then
  echo "❌ commit subject 不符合 Conventional Commits 格式"
  echo "   当前: $SUBJECT"
  echo "   期望: <type>[(scope)][!]: <subject>"
  echo ""
  echo "   type 可选: feat / fix / docs / refactor / perf / test / chore / build / ci / style / revert"
  echo "   示例:   feat: 新增支付回调重试"
  echo "           fix(redis): 修复分布式锁超时未释放"
  echo "           feat!: 重构订单状态机（不兼容）"
  echo ""
  echo "   紧急绕过: git commit --no-verify -m \"...\""
  exit 1
fi

# BREAKING CHANGE 必须在 footer 显式说明（防 feat! 写了但没说明）
if [[ "$SUBJECT" =~ !: ]]; then
  if ! echo "$MSG" | grep -qE 'BREAKING CHANGE:'; then
    echo "⚠️  检测到 breaking change 标记 (!)，但 footer 缺少 'BREAKING CHANGE:' 说明"
    echo "   请补充影响范围与迁移方式"
    exit 1
  fi
fi
```

> 首行 `#!/usr/bin/env bash` 而非依赖文件可执行位，是因为 `git add` 提交后钩子文件会丢失 `+x` 权限。脚本用 `bash` 显式调用规避该问题。

## 注册方式

> `core.hooksPath` 是**仓库级**配置，写进 `.git/config`，**只影响当前克隆**。每个开发者 clone 后只需执行一次。

### 方式 A：Makefile target（推荐）

在 [Makefile](../Makefile) 追加：

```makefile
.PHONY: install-hooks
install-hooks:
	git config core.hooksPath scripts/hooks
	@echo "✅ git hooks 已注册到 scripts/hooks"

.PHONY: test-hook
test-hook:
	@bash scripts/hooks/commit-msg <(printf '随便写点东西\n')
```

新成员执行：

```bash
make install-hooks
```

### 方式 B：手动注册

```bash
git config core.hooksPath scripts/hooks
# 验证
git config --local --get core.hooksPath   # 应输出 scripts/hooks
```

### 方式 C：直接放 `.git/hooks/`（不推荐）

```bash
cp scripts/hooks/commit-msg .git/hooks/commit-msg
chmod +x .git/hooks/commit-msg
```

> ⚠️ `.git/hooks/` 不进版本控制，**别人 clone 下来没有这个钩子**。`core.hooksPath` 才是仓库级方案。

## 验证

### 自测脚本

```bash
# 期望输出"❌ commit subject 不符合..."并 exit 1
bash scripts/hooks/commit-msg <(printf '随便写点东西\n')

# 期望通过（exit 0）
bash scripts/hooks/commit-msg <(printf 'feat: 测试 commit-msg hook\n')

# 期望通过且带 BREAKING CHANGE
bash scripts/hooks/commit-msg <(printf 'feat!: 重构订单状态机\n\nBREAKING CHANGE: 旧字段 order_state 已移除\n')

# 期望被拒：feat! 但缺 BREAKING CHANGE footer
bash scripts/hooks/commit-msg <(printf 'feat!: 重构订单状态机\n')
```

如果用了 `Makefile` 的 `test-hook` target：

```bash
make test-hook
```

### 端到端验证

```bash
# 通过：空 commit 也能跑出 message
git commit --allow-empty -m "chore: 验证 commit-msg hook"

# 通过：开启编辑器写 message，存盘后校验
git commit --allow-empty
# → 进入 vim，写入 "feat: 验证"，:wq
# → 期望落盘成功

# 被拒
git commit --allow-empty -m "随便写点"
# → 期望 git 直接报错并退出
```

## 行为对照表

| 操作 | 行为 |
|---|---|
| `git commit -m "feat: 新增心跳接口"` | ✅ 通过 |
| `git commit -m "fix redis lock"` | ❌ 拒收（缺冒号） |
| `git commit -m "[enhancement] xxx"` | ❌ 拒收（旧标签已废止） |
| `git commit -m "feat: 改协议" + body "BREAKING CHANGE: ..."` | ✅ 通过 |
| `git commit -m "feat!: 改协议"` 无 footer | ❌ 拒收（必须配套 BREAKING CHANGE） |
| `git commit` 进 vim 留空退出 | ❌ 拒收（空 message） |
| `git commit --no-verify -m "紧急: hotfix"` | ✅ 绕过（最后手段） |
| merge commit（`git merge ...` 触发的） | ✅ 自动放行（git 本就不跑 commit-msg） |
| `git commit -m "feat(redis): 修复"` | ✅ 通过（scope 可选） |
| `git commit -m "feat:"` | ❌ 拒收（subject 不能为空） |

## 紧急绕过

任何 `git commit` / `git commit -a` 等命令都可加 `--no-verify` 跳过钩子：

```bash
git commit --no-verify -m "hotfix: 紧急修复"
```

> **建议**：`--no-verify` 仅用于以下场景——
> 1. 真正紧急的 hotfix，事后必须补一个合规 commit 或 amend
> 2. `git rebase --continue` / `git merge --continue` 时的自动化 message
>
> 不建议作为"懒得改格式"的捷径。

## CI 兜底（推荐同步上）

本地 hook 绕不过去（`--no-verify`）。**Jenkinsfile 端必须再卡一次**才能真正兜住。在 `Jenkinsfile` 的 `Test` 阶段加：

```bash
git log -1 --pretty=%s | grep -qE '^(feat|fix|docs|refactor|perf|test|chore|build|ci|style|revert)(\(.+\))?!?: ' \
  || { echo "❌ 最新 commit 不符合 Conventional Commits"; exit 1; }
```

或扫最近 N 个 commit（防止有人 `push --no-verify` 一串脏数据）：

```bash
git log origin/$BRANCH..HEAD --pretty=%s | while read line; do
  echo "$line" | grep -qE '^(feat|fix|docs|refactor|perf|test|chore|build|ci|style|revert)(\(.+\))?!?: ' \
    || { echo "❌ 非合规 commit: $line"; exit 1; }
done
```

`JenkinsfileProd` 同步加。

## 钩子目录的可扩展性

`core.hooksPath scripts/hooks` 把整个目录当成 git 的 hooks 目录。**该目录下任何 `git` 识别的 hook 文件名都会被启用**。后续想加：

| Hook | 用途 |
|---|---|
| `pre-commit` | `gofmt -l` / `go vet ./...`，脏代码直接拒收 |
| `prepare-commit-msg` | 自动给 message 拼接 issue 号、co-author |
| `commit-msg` | 本文档 |
| `pre-push` | `go test ./...`，不过不让推 |

只要文件名命中 git 识别的 hook 列表就会被自动启用。

## 卸载 / 关闭

```bash
# 关闭仓库级 hooks（最干净）
git config --local --unset core.hooksPath

# 或者临时绕过一次
git commit --no-verify -m "..."
```

## 与现有约定的一致性

| 维度 | 当前状态 |
|---|---|
| 提交格式文档 | [`.gitmessage.txt`](../.gitmessage.txt)（已在 commit `9b2bf28`） |
| 项目级说明 | [CLAUDE.md](../CLAUDE.md) 第 96-107 行（已在 commit `cf6791e`） |
| 强制校验 | **未启用**——本文档为脚手架，按需落地 |
| 历史 commit | 不动（CC 迁移惯例：只约束未来） |

## 落地建议

如果你准备正式启用：

1. 落地 [Makefile](../Makefile) 的 `install-hooks` / `test-hook` 两个 target
2. 提交 `scripts/hooks/commit-msg` + `Makefile` 改动为一个独立 commit
3. `Jenkinsfile` 与 `JenkinsfileProd` 加 CI 兜底（见上文）
4. 通知所有协作者执行一次 `make install-hooks`
5. 允许一段时间双轨期（hook 仅本地 + CI 兜底），再考虑是否收紧
