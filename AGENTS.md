# dotfiles

本文件是给所有编码代理的说明，内容只在这里维护；`CLAUDE.md` 只有一行 `@AGENTS.md`，供 Claude Code 导入。

用 chezmoi 管理个人 Mac 的配置文件。本仓库就是 chezmoi 的源目录，推送到**公开**的 GitHub 仓库 Yixuling/dotfiles。

纳入、移除工具，或改动已有配置的做法之前，先读 `docs/plan.md`。它记录了已经定下的决策和理由，已定的事项不要重新讨论。

## 结构

- **源文件名和 Home 目录的对应**：源文件名按 chezmoi 规则映射到 Home 目录：`dot_` 对应 `.`，`private_` 表示权限 600/700，`.tmpl` 表示模板，`symlink_` 表示符号链接。
- **不会部署的文件**：以 `.` 开头的源文件和目录（`.chezmoi*` 除外）不会部署，比如 `.tools/`、`.githooks/`。
- **其余仓库自身的文件**：`AGENTS.md`、`docs/` 这类不以 `.` 开头的文件，必须写进 `.chezmoiignore`，否则会被部署到 `~` 下。
- **zsh 加载顺序**：入口是 `dot_zshrc`，它加载 `private_dot_config/zsh/init.zsh`，后者再按文件名编号顺序加载 `conf.d/*.zsh`。哪个文件必须排在 OMZ 加载（`60-plugins.zsh`）之前或之后，写在各文件的头注释里，改动之前先读。

## 纳入或修改文件

| 类型 | 做法 |
|---|---|
| 已纳入的普通文件 | 直接改 Home 目录里的实际文件，看过 `chezmoi diff` 后再按路径 `chezmoi re-add <文件>`；不带路径的 `re-add` 会把所有改动一起收进来 |
| 模板（`.tmpl`） | 改源目录里的模板，然后 `chezmoi diff`、`chezmoi apply`。`re-add` 不会覆盖模板 |
| 新文件 | 审核内容，按「整理新纳入的配置」整理后 `chezmoi add`。直接放在 Home 目录下、以 `.` 开头的，先在 `.chezmoiignore` 和 `.gitignore` 里放行 |
| 新模板（`.tmpl`） | 先看 Home 目录里有没有同名文件，有就对比并备份，再在源目录写模板并 `chezmoi apply` |
| 符号链接 | 先确认链接目标在其他机器上也存在，再 `chezmoi add --template-symlinks`。这个参数只把指向 Home 目录或源目录内部的绝对路径改写成模板变量 |
| 安装器自动写入的内容 | 先判断要不要保留，不要顺手收进来，见「已知干扰」 |
| 工具自动生成的文件、登录状态、本地数据库 | 不纳入，在 `docs/plan.md` 记一行原因。Home 目录下以 `.` 开头的条目默认已被两层 ignore 排除；在 `~/.config`、`~/Library` 里且可能含凭据的，要同时写进 `.chezmoiignore` 和 `.gitignore` |
| 删除已纳入的文件 | 删掉源文件和 Home 目录里的文件，再把目标路径写进 `.chezmoiremove`，让其他机器 apply 时也删掉。以后又纳入同一路径时，先删掉这一行 |
| 移除工具 | 备份配置；`rg --hidden -n -i -M 200 -g '!**/raycast/extensions/**' <工具> . ~/.config` 找全仓库和 `~/.config` 里的引用（含注释；`-M` 不打印超长行，压缩过的文件一行就有几百 KB）；再用 `rg -l -i -g package.json <工具> ~/.config/raycast/extensions` 查有没有 Raycast 扩展依赖它；删 Brewfile 条目并 apply；确认它没在运行后 `brew uninstall`；`trash` 配置和状态目录，已纳入的配置按上一行处理。另一台要手动卸载，chezmoi 不会卸载软件 |

**讨论新工具**：`.tools/config-coverage` 列出 `~/.config` 下和 Home 目录里以 `.` 开头、还没有结论的条目，每个按下面的流程处理。

1. 查使用证据：shell 历史（已去重，只能看有没有用过，不能看次数）、别名、其他配置和 Raycast 扩展的引用、App 使用情况。
2. 用 `mattpocock-skills:grilling` 技能拷问我，至少定下四件事：软件保留还是移除；怎么安装；哪些配置文件纳入（先查它在 `~/.config` 之外还有哪些文件，如 `~/Library`）；不在配置文件里的设置和附属包（App 偏好、插件、全局工具）怎么恢复。
3. 我确认理解一致后才动手，并把结论写进 `docs/plan.md`。

**整理新纳入的配置**：

1. 把原文件备份到 `~/.local/state/backups/dotfiles/<YYYY-MM-DD-HHMM>-<工具>/`，附 `说明.txt`，写明原路径、改动和回滚命令。
2. 导出生效配置：`.tools/config-snapshot <工具>`；还不支持的工具，有办法导出就先给脚本加上。
3. 按用途分组；注释写在设置上方，说明作用或原因；删掉与默认值相同的项。
4. 再导出一次并 diff，除了有意改动的项，应该完全一致。

**完成的标准**：`chezmoi diff --exclude=scripts,externals` 输出为空，`chezmoi verify --exclude=scripts,externals` 返回 0。

- 一定要排除 scripts：带 `run_` 脚本以后，完整的 `verify` 会一直失败。
- 不带排除参数的完整 `chezmoi diff` 仍然要人工看一遍，脚本和 externals 的变化都在里面。

**同步 README**：增删或改名 shell 函数、别名、快捷键时，同步 README「常用命令和快捷键」。

**补 ignore 规则后清理源文件**：文件被 `.chezmoiignore` 排除以后，`chezmoi forget` 会报 `not managed`，不再处理它。这时直接 `trash` 掉源目录里对应的那个文件即可。

**`.DS_Store`**：在源目录里会存成 `dot_DS_Store`，所以 `.chezmoiignore` 里有 `**/.DS_Store`，`.gitignore` 里有 `dot_DS_Store`，两层都要拦。

## 公开仓库

推上去的内容和提交元数据会永久留在 git 历史里，所以敏感内容一律不进源目录。

- **ignore 文件**：`.chezmoiignore` 只管「不部署」，`.gitignore` 才管「不提交」。
- **pre-commit 和 pre-push hook**：检查什么、怎么处理，见 `.githooks/` 下各文件的注释。需要手动做的：
  - 每次克隆后执行 `git config core.hooksPath .githooks`，并创建本机名单 `.git/info/denylist`，每行写一个个人标识：`/Users/<用户名>`、私有仓库名。
  - 确认是 gitleaks 误报时，在该行加 `gitleaks:allow` 注释；其他误报用 `--no-verify` 跳过。
- **提交前检查**：hook 拦不住需要判断的内容，所以仍要看一遍暂存区的全部差异，包括链接目标、Brewfile 里的 tap 地址、工具配置里的服务器地址和账户名。chezmoi 的 secret 警告要逐条核对。
  - 已知误报：`30-history.zsh` 里的密钥过滤规则。
- **需要密钥时**：用 chezmoi 模板配合 1Password CLI（`op`）读取，具体见 `docs/plan.md`「密钥与提交」。

## 工具

```sh
# 改 zsh 配置后的验证：只做 zsh -n 语法检查不够，要对比改前改后的行为快照。
# 快照导出的内容和干净环境的启动方式，见脚本开头的说明。
python3 -I .tools/zsh-snapshot.py > /tmp/before.txt   # 改动前
python3 -I .tools/zsh-snapshot.py > /tmp/after.txt    # 改动后，再 diff；除了有意改动的项，应该完全一致
python3 -I .tools/zsh-snapshot.py --time              # 启动耗时，目前约 0.09s

# 改了历史记录的写入、过滤或 noh / yoh：实测哪些命令会写进历史文件，新的规则加进脚本里的用例。
.tools/zsh-history-check

# 改了补全、fzf 界面或按键绑定，或要在真实终端里试其他交互行为：快照看不到交互效果，要实际按一遍，包括按回车后的结果。
# 每个参数是一步，按完打印画面；zoxide 数据库和历史用副本，其余命令会真的执行，见脚本开头的说明。
.tools/zsh-tty 'zi dotfiles\r' '\r' 'pwd\r'

# zsh-snapshot.py 和 zsh-tty 默认用 TERM=xterm-256color；要测 Rex 终端里的表现，都加 --term xterm-rex

# 在隔离目录里试验 chezmoi 的行为，不碰真实的源目录、Home 目录和本机配置
.tools/chezmoi-sandbox /tmp/cz <chezmoi 参数...>
```

## 已知干扰

Antigravity CLI 安装器会往 `~/.zshrc` 和 `~/.zprofile` 末尾追加一行 `export PATH="/Users/<用户名>/.local/bin:$PATH"`。这行和 `.zprofile` 里已有的设置重复，发现后删掉即可，不要 re-add 进仓库。
