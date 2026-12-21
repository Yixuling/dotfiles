# dotfiles

用 chezmoi 管理个人 Mac 的配置文件。本仓库就是 chezmoi 的源目录，推送到**公开**的 GitHub 仓库 Yixuling/dotfiles。

目前服务两台个人 Mac：一台叫 `MacBook`，另一台以后接入。两台装的软件可能不同，源目录所在位置也可能不同。

## 进度

下面各节写的是现状；标「计划」的是已经定下、还没实现的内容。每完成一步，就把对应的「计划」改写成现状。

1. ✅ 写入本文件
2. 在 `.chezmoi.toml.tmpl` 里加上机器名询问 → 见「多机器」
3. 加 OMZ 和插件的 externals，关闭 OMZ 自带的更新，加上更新提醒 → 见「依赖」「更新提醒」
4. 加 Brewfile 和安装脚本 → 见「依赖」；同时写 README，内容是新机器复原流程
5. 纳入 `~/.config/git`：凭据 helper 改用 PATH 里的 `gh`，不写死 `/opt/homebrew/bin/gh`；`gh` 和 `git-delta` 列进公共 Brewfile
6. 逐个讨论并纳入终端和 CLI 工具的配置（ghostty、starship、mise、lazygit、zellij、eza、zed、hammerspoon、gh 等），讨论完一个纳入一个

暂不纳入：Claude Code 指令文件、`~/.ssh/config`、`.config/zsh/completions/_trove`（它是指向另一个本地仓库的补全链接）。

## 结构

- **源文件名和家目录的对应**：源文件名按 chezmoi 规则映射到家目录：`dot_` 对应 `.`，`private_` 表示权限 600/700，`.tmpl` 表示模板，`symlink_` 表示符号链接。
- **不会部署的文件**：以 `.` 开头的源文件和目录（`.chezmoi*` 除外，比如 `.tools/`）不会部署，它们是仓库自己用的。
- **zsh 加载顺序**：入口是 `dot_zshrc`，它加载 `private_dot_config/zsh/init.zsh`，后者再按文件名编号顺序加载 `conf.d/*.zsh`。哪个文件必须排在 OMZ 加载（`60-plugins.zsh`）之前或之后，写在各文件的头注释里，改动之前先读。

## 纳入或修改文件

按文件类型处理：

| 类型 | 做法 |
|---|---|
| 已纳入的普通文件 | 直接改家目录里的实际文件，看过 `chezmoi diff` 后再按路径 `chezmoi re-add <文件>`；不带路径的 `re-add` 会把所有改动一起收进来 |
| 模板（`.tmpl`） | 改源目录里的模板，然后 `chezmoi diff`、`chezmoi apply`。`re-add` 不会覆盖模板 |
| 新文件 | 审核内容后 `chezmoi add` |
| 符号链接 | 先确认链接目标在其他机器上也存在，再 `chezmoi add --template-symlinks`。这个参数只把指向家目录或源目录内部的绝对路径改写成模板变量 |
| 安装器自动写入的内容 | 先判断要不要保留，不要顺手收进来，见「已知干扰」 |

**完成的标准**：`chezmoi diff --exclude=scripts,externals` 输出为空，`chezmoi verify --exclude=scripts,externals` 返回 0。

- 一定要排除 scripts：带 `run_` 脚本以后，完整的 `verify` 会一直失败。
- 不带排除参数的完整 `chezmoi diff` 仍然要人工看一遍，脚本和 externals 的变化都在里面。

**公开仓库**：推上去的内容和提交元数据（作者邮箱已确认可以公开）会永久留在 git 历史里。

- **提交前检查**：看一遍暂存区的全部差异，包括链接目标、Brewfile 里的 tap 地址、工具配置里的服务器地址和账户名。chezmoi 的 secret 警告要逐条核对。
  - 已知误报：`30-history.zsh` 里的 `HISTORY_IGNORE` 规则。
- **敏感内容一律不进源目录**。两个 ignore 文件分工不同：
  - `.chezmoiignore` 按目标路径排除，作用是「不部署」。
  - `.gitignore` 作用是「不提交」。
- **需要密钥时**：用 chezmoi 模板配合 1Password CLI（`op`）读取，不用 age 或 gpg 加密文件，因为不想再额外管理一把私钥。加第一个密钥模板时，要同步修改复原流程：先装好并登录 `op`，否则 `chezmoi diff` 会因为模板渲染不出来而失败。
- **不开 chezmoi 的 `git.autoCommit` 和 `autoPush`**：每次提交都要先人工检查。

**源目录里的非配置文件**：源目录里不以 `.` 开头的文件，都会被当成部署目标，比如本文件会被部署成 `~/CLAUDE.md`。新增这类文件时，要同步加进 `.chezmoiignore`。

**补 ignore 规则后清理源文件**：文件被 `.chezmoiignore` 排除以后，`chezmoi forget` 会报 `not managed`，不再处理它。这时直接 `trash` 掉源目录里对应的那个文件即可。

**`.DS_Store`**：在源目录里会存成 `dot_DS_Store`，所以 `.chezmoiignore` 里有 `**/.DS_Store`，`.gitignore` 里有 `dot_DS_Store`，两层都要拦。

**源目录位置**：源目录不在 chezmoi 的默认位置。`.chezmoi.toml.tmpl` 会在 `chezmoi init` 时把实际路径写进本机配置的 `sourceDir`，所以源目录放在哪都行。已经初始化过的机器不依赖这个模板，但新机器 init 时需要它。

## 多机器

- **配置文件**：两台机器部署同一套，不按机器区分。没装对应软件时，配置文件就闲置不用。这样做是为了不让每个文件都变成模板，那样维护成本会翻倍。
  - zsh 并不是所有依赖都做了「缺失时跳过」：OMZ、插件、fzf 是无条件加载的。完整执行一次 apply 就会把它们装齐，所以接受这一点。如果 shell 起不来，用 `zsh -f` 进去排查。
- **git 身份**：两台相同。以后如果需要按目录使用不同身份，用 git 自带的 `includeIf`。
- **Brewfile**：按机器名分段，这是唯一按机器区分的地方。（计划）
  - 机器名用 `promptStringOnce` 在 init 时询问一次，存在本机配置的 `[data]` 里。
  - 改名：执行 `chezmoi init --prompt` 重新回答，再同步修改 Brewfile 模板里用来比较的名字。

## 依赖

现状：以下依赖需要在新机器上手动装好，chezmoi 不负责安装。

- Oh My Zsh，以及 `60-plugins.zsh` 里列出的 4 个第三方插件
- brew 软件：fzf、fd、eza、bat、vivid、starship、zoxide
- mise

计划：

- **OMZ 和插件**：在 `.chezmoiexternal.toml` 里用 `type = "git-repo"` 声明，配置 `refreshPeriod = "336h"`、`pull.args = ["--ff-only"]`。分叉时停下来，不自动合并。
  - 接管本机已有的目录前，先核对 remote 和工作区是否干净。chezmoi 对已存在的目录只执行 `git pull`，不会核对 URL。
  - 关闭 OMZ 自带的更新。相关设置要放在 `source oh-my-zsh.sh` 之前。
  - 更新时会直接运行上游的新代码。我们接受这个风险，出了问题用 `git reflog` 回退。
  - 需要强制刷新时执行 `chezmoi apply -R`。
- **Brewfile**：
  - 用 `brew bundle dump --formula --cask --tap` 生成，不收 VS Code 扩展和 uv 工具，它们各有自己的管理方式。
  - 先全部放进公共段，第二台明确不要某个软件时，再移到本机段。
- **安装脚本**：用 `run_onchange_` 脚本执行 `brew bundle install --no-upgrade`。
  - 只补装缺的；不升级，升级由手动 `brew upgrade` 负责；不卸载，不执行 `cleanup`，免得误删临时装的软件。
  - 脚本里要嵌入渲染后 Brewfile 的 `sha256sum`，否则 Brewfile 变了也不会触发重新执行。
  - 手动卸载了某个软件的话，脚本不会自动补装，可以用 `brew bundle check` 检查。
- **mise**：用官方安装脚本安装到 `~/.local/bin/mise`，不放进 Brewfile。`80-tools.zsh` 生成补全时写死了这个路径。复原时手动执行官方安装脚本，再执行 `mise install`。

## 更新提醒（计划）

取代 OMZ 原来的更新提示，统一提醒更新 dotfiles、OMZ 和插件三样。

- **怎么判断**：zsh 启动时，用 glob 限定符检查源仓库 `.git/FETCH_HEAD` 的修改时间，不调用外部命令。超过 14 天就打印一行提示，让你执行 `chezmoi update`。只打印提示，不弹询问，免得卡住新开的终端。
- **为什么看这个文件**：`chezmoi update` 会执行 `git pull`，即使没有新提交，也会写入 `FETCH_HEAD`。`refreshPeriod` 同样是 14 天，所以那次 update 也会把 externals 一起拉取下来。
- **不用 `run_after_` 脚本记录时间戳**：本地经常 apply 会一直刷新时间戳，导致不提醒；这种脚本还会让 `verify` 一直失败。
- **新机器**：刚克隆的仓库里没有 `FETCH_HEAD`，这时改用克隆时间计算，避免刚装好就提示。
- **局限**：它不联网检查，只按时间提醒。
- **实现**：提醒脚本需要知道源目录在哪，所以要单独做成一个 `.tmpl` 文件。

## 改 zsh 配置后的验证

只做 `zsh -n` 语法检查不够，要对比改前改后的 shell 行为。快照导出的内容和干净环境的启动方式，见脚本开头的说明。

```sh
python3 -I .tools/zsh-snapshot.py > /tmp/before.txt   # 改动前
python3 -I .tools/zsh-snapshot.py > /tmp/after.txt    # 改动后
diff /tmp/before.txt /tmp/after.txt                   # 除了有意改动的项，应该完全一致
python3 -I .tools/zsh-snapshot.py --time              # 启动耗时，目前约 0.10s
```

## 新机器复原

现状（第 4 步完成后移到 README）：

1. 安装 Homebrew，并执行安装器最后提示的 `shellenv` 命令，确认当前 shell 能找到 `brew`。
2. `brew install chezmoi gh`，然后 `gh auth login`。
3. 用官方脚本安装 mise。
4. 手动装好「依赖」一节里列出的 OMZ、插件和 brew 软件。
5. 把仓库克隆到任意目录，执行 `chezmoi init --source <该目录>`。
6. 执行 `chezmoi diff`，检查会覆盖哪些现有文件，确认后执行 `chezmoi apply`。
7. 执行 `mise install`，然后开一个新的 login shell 验证。

## 已知干扰

Antigravity CLI 安装器会往 `~/.zshrc` 和 `~/.zprofile` 末尾追加一行 `export PATH="/Users/<用户名>/.local/bin:$PATH"`。这行和 `.zprofile` 里已有的设置重复，发现后删掉即可，不要 re-add 进仓库。
