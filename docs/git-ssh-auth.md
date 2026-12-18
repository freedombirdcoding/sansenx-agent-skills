# 本仓库的 Git SSH 认证配置说明

记录本仓库从「GitHub token 内嵌 URL」切换为「SSH 密钥认证」的完整配置，供后续维护与问题排查参考。

## 最终形态

```bash
# remote 使用 SSH 地址（不再含 token）
git remote -v
# origin  git@github.com:freedombirdcoding/sansenx-agent-skills.git

# 仓库级 SSH 钥匙指定
git config core.sshCommand
# ssh -i ~/.ssh/gh_sansenx -o IdentitiesOnly=yes
```

## 配置原理：core.sshCommand

`git config core.sshCommand` 是 **Git 仓库级**配置，作用是：这个仓库执行所有需要 SSH 的 git 操作（fetch / push / ls-remote）时，用指定的 ssh 命令建立连接，而不是裸调 `ssh`。

```bash
git config core.sshCommand "ssh -i ~/.ssh/gh_sansenx -o IdentitiesOnly=yes"
```

两个参数的含义：

- `-i ~/.ssh/gh_sansenx`：强制使用指定私钥，本仓库专用 GitHub 自动化认证。
- `-o IdentitiesOnly=yes`：只尝试 `-i` 指定的这一把钥匙，不去尝试 ssh-agent 或默认钥匙，避免认证行为受环境影响。

### 为什么用仓库级配置而不是 ~/.ssh/config

- `~/.ssh/config` 是全局文件，由用户手动维护，Agent **禁止修改**该文件（全局钥匙布局服务于其他用途）。
- 仓库级配置只影响本仓库，其他项目、其他主机的行为零影响。

## 钥匙分工

| 钥匙 | 密码 | 用途 |
| --- | --- | --- |
| `~/.ssh/gh_sansenx` | 无 | 仅本仓库的 GitHub 自动化 git 操作（Agent 可非交互执行 fetch/push） |
| 用户其他钥匙 | 有密码 | 日常使用，不参与本仓库自动化 |

带密码的私钥在非交互环境（Agent、CI、脚本）中无法输入密码，认证必然失败，因此自动化场景需要专用无密码钥匙。无密码钥匙的安全边界：文件本身泄露即可被冒用，因此只授权给单一用途，泄露时单独吊销即可。

## 排查记录（切换过程中踩过的坑）

1. **公钥指纹核对**：GitHub 网页上 key 条目显示的指纹应与本机 `ssh-keygen -lf ~/.ssh/gh_sansenx.pub` 输出一致；不一致说明复制带入了多余字符。
2. **Key type 必须是 Authentication Key**：添加时若选成 Signing Key，key 能通过公钥协商（`Server accepts key`）但认证始终 `Permission denied (publickey)`。
3. **私钥密码是隐形杀手**：`Server accepts key` 只代表公钥已注册；签名阶段需要密码时，非交互环境直接失败，报错同样是 `Permission denied (publickey)`，与「key 没注册」难区分——用 `ssh -vT` 看 `Server accepts key` 是否出现即可区分。
4. **22 端口不稳时**：可用 `ssh -p 443 git@ssh.github.com -T` 测试 443 通道；本仓库最终未启用，因问题根因是私钥密码而非网络。

## 验证命令

```bash
ssh -i ~/.ssh/gh_sansenx -o IdentitiesOnly=yes -T git@github.com
# 期望输出: Hi freedombirdcoding! You've successfully authenticated...

git fetch origin && git status -sb   # 无报错即 fetch 正常
```

## 相关安全事项

旧的 GitHub PAT 曾以明文内嵌在 remote URL（`.git/config`）中，SSH 切换完成后已在 GitHub 网页上 revoke。今后不再使用 token 方式认证。
