# Conventional Commits type 详细说明

本文档配套 [`.gitmessage.txt`](../.gitmessage.txt) 与 [CLAUDE.md](../CLAUDE.md) 第 96-107 行——前者给出格式与白名单，后者给出简介入口。**遇到"这个改动该用哪个 type"的判断困难时，回到本文档**。

> 所有 type 均支持可选 `scope`：`feat(redis): xxx`、`fix(handler): xxx`。
> `scope` 用名词、尽量短，**不要发明新 scope**——下面 11 种之外没有合法 type。

---

## 11 种 type 速查

| Type | 一句话定义 | 触发条件 |
|---|---|---|
| `feat` | 新功能 | 用户可见的增量能力 |
| `fix` | 修 bug | 行为从"坏"变"好" |
| `docs` | 仅文档 | 0 行生产代码改动 |
| `refactor` | 重构 | 调整代码结构、**不改外部行为** |
| `perf` | 性能优化 | 可量化的提速 / 降资源 |
| `test` | 仅测试 | 0 行生产代码改动 |
| `chore` | 杂项 | 上面 8 类都不属于的工程杂务 |
| `build` | 构建系统 | 影响 `make build` / `Dockerfile` / 依赖 |
| `ci` | CI 配置 | `Jenkinsfile` / `.github/` 流水线 |
| `style` | 代码格式 | 不影响语义的格式调整 |
| `revert` | 回滚 | 撤销某次历史 commit |

---

## 逐项详解（含 示例 场景）

### `feat` —— 新功能

**作用**：用户（含调用方、运维）可见的**新能力**。

**何时使用**：
- 新增 endpoint（OpenAPI + service 都改了）
- 新增 cron job
- 新增业务能力（即便不是新 endpoint，比如新增 Redis 锁封装供其他 service 用）

**示例 场景**：
- `feat: 新增服务心跳接口 /healthz` （commit `5abece4`）
- `feat: 新增订单退款接口`
- `feat(redis): 新增分布式锁封装 entities.RedisLock`

**反例**：
- 把已有 endpoint 重命名 → `refactor`
- 给已有功能加新参数 → 看行为变化决定；用户能感知到是 `feat`，内部参数仍是 `refactor`

---

### `fix` —— 修复 bug

**作用**：让行为从"错误 / 异常"回到"正确"。

**何时使用**：
- 修了用户报告的真实 bug
- 修了某个边界场景下会 panic / 死循环 / 数据错乱
- 修了某个安全漏洞

**示例 场景**：
- `fix: 修复支付回调签名校验在 refund 事件下漏检的问题`（commit `9488d38`）
- `fix(db): 修复订单状态机未校验退款金额非负`

**反例**：
- 修了一个 typo 让代码更清晰 → `refactor`
- 性能优化 → `perf`
- 加了 missing 的 error log → 看场景：纯补日志是 `chore`，修了"漏 log 导致 bug 难排查"是 `fix`

---

### `docs` —— 仅文档

**作用**：只改文档，**0 行生产代码变更**。

**何时使用**：
- CLAUDE.md / README / `docs/` 目录内容调整
- 注释 / godoc 改写
- OpenAPI yaml 的 `info` / `description` 字段（不影响 schema 的部分）

**示例 场景**：
- `docs: 补充 JenkinsfileProd 触发方式说明`（commit `8740ab4`）
- `docs: 修正 CLAUDE.md 中环境变量表格笔误`

**反例**：
- 改 CLAUDE.md 的同时改了 `service/*.go` → **拆成两个 commit**：`docs: ...` + `feat/fix/...`
- 改 swagger/openapi.yaml 改动了 schema → 不是 docs，是 `feat` / `refactor`

---

### `refactor` —— 重构

**作用**：调整代码结构，**外部行为不变**。修 bug / 提性能 / 加功能都不算。

**何时使用**：
- 抽公共函数 / 公共类型
- 重新组织包结构（`entities/` 下重新归类）
- 改实现方式但输入输出一致（如把 `map[string]int` 换成 `[]struct{...}` 但 API 形态不变）
- 修代码味道（命名、圈复杂度）

**示例 场景**：
- `refactor(redis): 抽离分布式锁到 entities.RedisLock`
- `refactor: 将 service 层中硬编码的订单状态字符串移到 entities 常量`

**反例**：
- 修了 bug → `fix`
- 性能明显提升 → `perf`
- 用户能感知到行为变化（即便"变好"）→ `feat` 或 `fix`

---

### `perf` —— 性能优化

**作用**：让代码**变快 / 变省资源**，且可量化。

**何时使用**：
- 加索引、查表代替循环
- 减少 N+1 查询
- 改用流式处理避免 OOM
- 缓存命中

**示例 场景**：
- `perf: 订单列表查询加 (user_id, status) 复合索引`
- `perf: 微信支付回调日志改为异步落盘`

**反例**：
- 代码可读性变好但没量化提速 → `refactor`
- 用了 `sync.Pool` 但实际不可测量 → `refactor`（除非有压测数据）

---

### `test` —— 仅测试

**作用**：只改测试代码，**0 行生产代码变更**。

**何时使用**：
- 在 `tests/` 或 `*_test.go` 加新用例
- 修测试断言
- 改测试 fixture

**示例 场景**：
- `test: 补充 upus 解析器在 D2 帧长度异常的边界用例`
- `test: 增加订单退款状态机的状态迁移表测试`

**反例**：
- 改生产代码同时加测试 → **拆 commit**：`feat/fix: ...` + `test: 补充 xxx 场景`
- 改 mock 数据 → 看场景：纯测试数据是 `test`，同时改了生产代码是别的 type

---

### `chore` —— 杂项

**作用**：上面 8 类都不属于的工程杂务。

**何时使用**：
- 改 `.gitignore`
- 提交模板（`.gitmessage.txt`）
- 本地开发脚本（`run.sh` / `git_push.sh` / `send.sh`）
- IDE 配置（`.vscode/` / `.idea/`）—— ⚠️ 通常不进版本库
- 删除遗留的死代码 / 死文件
- 重命名目录但**不改语义**（如 `upus` → `upus_legacy` 然后逐步迁）

**示例 场景**：
- `chore: 新增 Conventional Commits 提交模板 .gitmessage.txt`（commit `9b2bf28`）
- `chore: 删除已废弃的 v1_get_random_key_route_spec.go`

**反例**：
- 改了 `Dockerfile` → `build`
- 改了 `Jenkinsfile` → `ci`
- 改了 `Makefile` 中构建相关 target → `build`
- 改了 `Makefile` 中 `install-hooks` 这种非构建 target → `chore`

---

### `build` —— 构建系统

**作用**：影响**最终产物的构建过程**或**外部依赖**。

**何时使用**：
- `Dockerfile` / `Makefile` 中构建相关 target
- `go.mod` / `go.sum`（依赖升级、新增）
- `scripts/build.sh`
- 编译参数 / `-ldflags` 调整

**示例 场景**：
- `build: 升级 Dockerfile 基础镜像到 golang:1.26`
- `build: go.mod 升级 lion 依赖到 v1.2.3`
- `build: Makefile 增加 race 检测 target`

**反例**：
- 改 `Jenkinsfile` 怎么触发构建 → `ci`（构建产物本身没变）
- 改本地开发 `run.sh` 怎么启 → `chore`（不是产物构建）

---

### `ci` —— CI 配置

**作用**：只影响 CI 流水线本身，**不改构建产物**。

**何时使用**：
- `Jenkinsfile` / `JenkinsfileProd`
- `.github/workflows/` / `.gitlab-ci.yml`
- CI 脚本（`scripts/entrypoint.sh` 中跟流水线对接的部分）
- CI cache 策略 / artifact 配置

**示例 场景**：
- `ci: JenkinsfileProd 加 changelog 自动归档`
- `ci: Jenkinsfile 的 Test 阶段增加 commit format 校验`

**反例**：
- 改 `Dockerfile` → `build`
- 改 `entrypoint.sh` 中**容器内启动逻辑** → 看是镜像内的（`build`）还是部署期的（`chore`）

---

### `style` —— 代码格式

**作用**：不影响代码语义的**纯格式调整**。

**何时使用**：
- `gofmt` / `goimports` 跑了
- import 分组调整
- 统一命名风格（如全局 `xxxID` → `xxxId`，前提是机械替换）
- 删多余空行 / 注释

**示例 场景**：
- `style: 跑 goimports 统一 service 层 import 顺序`
- `style: 修正 entities 包内常量的对齐`

**反例**：
- 重命名让可读性**变好**（不是机械替换）→ `refactor`
- 改了逻辑 → `feat` / `fix` / `refactor`
- 引入新 lint 规则 → `chore`（不是单纯改格式）

---

### `revert` —— 回滚

**作用**：撤销某次历史 commit。

**何时使用**：
- `git revert <hash>` 生成后，**手动把 message 改成 CC 格式**

**示例 场景**：
- `revert: feat: 新增服务心跳接口 /healthz 与就绪探针 /readyz`
  （回滚 commit `5abece4`）
- 多个 commit 一起 revert：`revert: feat: 重构订单状态机（#456）`

**反例**：
- 删了某段代码但**不是 revert 特定 commit** → `refactor` 或 `chore`
- 修了某次 commit 引入的 bug → `fix`（不要 revert + 重做）

---

## 决策树

遇到"该选哪个 type"的纠结时，按顺序判断：

```
1. 用户能感知到的新能力？           → feat
2. 修了真实 bug？                   → fix
3. 有可量化的性能提升？              → perf
4. 只改文档、0 行生产代码？          → docs
5. 只改测试、0 行生产代码？          → test
6. 改了 Dockerfile / Makefile 构建部分 / go.mod？  → build
7. 改了 Jenkinsfile / GitHub Actions？           → ci
8. 纯格式（gofmt / import 顺序）？    → style
9. 调代码结构、不改行为、不修 bug？    → refactor
10. 回滚某次特定 commit？             → revert
11. 都不是（.gitignore / 模板 / 死代码删除）  → chore
```

**辅助判断**：
- 这个 commit **生产代码变了 0 行**吗？ → 只可能是 `docs` / `test` / `style`（如果只是空格调整）
- 这个 commit **修了用户报告的问题**吗？ → `fix`（不是 `refactor`）
- 这个 commit **会让 CHANGELOG 单独成段**吗？ → `feat` / `fix` / `perf`，其他 type 不入 CHANGELOG

---

## 与 git log 的对照

仓库最近几次历史（含迁移前）：

```
cf6791e docs: 更新提交规范章节，指向 .gitmessage.txt
9b2bf28 chore: 新增 Conventional Commits 提交模板 .gitmessage.txt
5abece4 [enhancement] 新增服务心跳接口 /healthz 与就绪探针 /readyz   ← 旧格式，迁移前
1eb5ebc [enhancement] 引入claude code                              ← 旧格式，迁移前
8740ab4 [change] docs                                              ← 旧格式，迁移前
```

> 迁移前 commit 的 `[xxx]` 前缀**不修改**——git 历史不应重写。新 commit 一律 CC 格式。
