# 决策记录

已定的决策和理由。已定的事项不要重新讨论，除非实施时发现它行不通。

暂不纳入：`~/.agents`（多个编码代理共用的技能，大多能用各自的工具重装；其中 `create-readme` 改过内容，重装会丢掉修改，要在机器之间手动复制）、`~/.ssh/config`、`.config/zsh/completions/_trove`（它是指向另一个本地仓库的补全链接）。

## 多机器

服务两台个人 Mac，机器名是 `MacBook` 和 `mac-mini`（从 MacBook 用 `ssh mac-mini` 连接）。两台装的软件可能不同，源目录所在位置也可能不同。

改 PATH、语言运行时或 shell 启动文件前，先在两台上都查一遍影响。`mac-mini` 上运行着 Homebridge，它的启动项固定用 `/usr/local/bin/node`，不用 mise 的 Node。

- **源目录位置**：`.chezmoi.toml.tmpl` 会在 `chezmoi init` 时把实际路径写进本机配置的 `sourceDir`，所以源目录放在哪都行。模板改动后，已经初始化过的机器要重新执行一次 `chezmoi init` 才会更新本机配置。
- **配置文件**：两台机器部署同一套，不按机器区分。没装对应软件时，配置文件就闲置不用。这样做是为了不让每个文件都变成模板，那样维护成本会翻倍。
  - zsh 并不是所有依赖都做了「缺失时跳过」：OMZ、插件、fzf 是无条件加载的。完整执行一次 apply 就会把它们装齐，所以接受这一点。如果 shell 起不来，用 `zsh -f` 进去排查。
- **git 身份**：两台相同。以后如果需要按目录使用不同身份，用 git 自带的 `includeIf`。
- **机器名**：用 `promptStringOnce` 在 init 时询问一次，存在本机配置的 `[data]` 里，模板中用 `.machine` 读取。
  - 没有终端可交互时（脚本、agent），用 `chezmoi init --promptString '机器名=<名字>'` 作答。
  - 改名：执行 `chezmoi init --prompt` 重新回答，再同步修改 Brewfile 模板里用来比较的名字。
- **Brewfile**：按机器名分段，这是唯一按机器区分的地方。目前全部在公共段，还没有本机段。

## 依赖

由 chezmoi 安装的：

- **OMZ 和插件**：在 `.chezmoiexternal.toml` 里用 `type = "git-repo"` 声明，不存在时克隆，已存在时每 14 天最多拉取一次。
  - `pull.args = ["--ff-only"]`：分叉时停下来，不自动合并。这时整个 apply 会报错中止，处理好分叉后重新执行。
  - chezmoi 对已存在的目录只执行 `git pull`，不会核对 URL。接管已有目录前，先核对 remote 和工作区是否干净。
  - OMZ 自带的更新已在 `60-plugins.zsh` 里关闭。
  - 更新时会直接运行上游的新代码。我们接受这个风险，出了问题用 `git reflog` 回退。
  - 需要强制刷新时执行 `chezmoi apply -R`。
- **Brewfile**：源文件是 `private_dot_config/homebrew/Brewfile.tmpl`，部署到 `~/.config/homebrew/Brewfile`，这是 `brew bundle --global` 的默认位置。
  - 初版用 `brew bundle dump --formula --cask --tap` 生成，之后手动增删，按用途分组。不要重新 dump 覆盖，会丢掉分组和注释。不收 VS Code 扩展，它有自己的管理方式；也不收 Python 命令行工具，它们由 mise 管理。
  - 先全部放进公共段，第二台明确不要某个软件时，再移到本机段。
  - 机器上已手动安装的 App 要先接管：退出 App（开着时接管，1Password 崩溃过），再执行 `brew install --cask --adopt <名字>`。终端程序需要有「系统设置 → 隐私与安全性 → App 管理」权限，否则会报 `Operation not permitted`。
- **`~/.config/homebrew/brew.env`**：brew 自己的环境变量，按普通文件纳入。brew 只在有 `XDG_CONFIG_HOME` 时读这个位置，它在 `dot_zprofile` 里设置；从 GUI 等没有这个变量的环境调用 brew 时不生效。同目录的 `trust.json.lock` 是自动生成的，不纳入。
- **安装脚本**：`.chezmoiscripts/run_onchange_after_install-packages.sh.tmpl` 执行 `brew bundle install --no-upgrade`。
  - 放在 `.chezmoiscripts/` 里：放在根目录时，pre-commit hook 会把它当成误部署到 Home 目录的文件而拦下。
  - 用 `after`：先部署好配置文件，某个软件装失败也不影响。失败后下次 apply 会重试。
  - 只补装缺的；不升级，升级由手动 `brew upgrade` 负责；不卸载，不执行 `cleanup`，免得误删临时装的软件。
  - 脚本里嵌入了渲染后 Brewfile 的 `sha256sum`，否则 Brewfile 变了也不会触发重新执行。
  - 手动卸载了某个软件的话，脚本不会自动补装，可以用 `brew bundle check --global --no-upgrade --verbose` 检查。

手动安装的：

- **mise**：用官方安装脚本安装到 `~/.local/bin/mise`，不放进 Brewfile。README 复原流程里的 `mise install` 按这个路径调用。

## 更新提醒

由 `95-update-reminder.zsh.tmpl` 实现，统一提醒更新 dotfiles、OMZ 和插件三样。做成模板是因为它要知道源目录在哪。

- **怎么判断**：zsh 启动时，用 glob 限定符检查源仓库 `.git/FETCH_HEAD` 的修改时间，不调用外部命令。超过 14 天就打印一行提示，让你执行 `chezmoi update -R`。只打印提示，不弹询问，免得卡住新开的终端。
- **为什么看这个文件**：`chezmoi update` 会执行 `git pull`，即使没有新提交，也会写入 `FETCH_HEAD`。
- **为什么带 `-R`**：externals 的 14 天周期从各自上次拉取算起，和 `FETCH_HEAD` 的起点不同。不强制刷新时，还在周期内的 externals 会被跳过，提示却已经消失。
- **不用 `run_after_` 脚本记录时间戳**：本地经常 apply 会一直刷新时间戳，导致不提醒；这种脚本还会让 `verify` 一直失败。
- **新机器**：刚克隆的仓库里没有 `FETCH_HEAD`，这时改看克隆时生成的 `.git/description`，避免刚装好就提示。
- **局限**：它不联网检查，只按时间提醒。

## zsh 启动缓存

`init.zsh` 里的 `_source_cached` 缓存 starship、zoxide 的初始化代码、vivid 配色，以及 mise 和它所装工具的补全，存在 `~/.cache/zsh/init`，删掉会自动重新生成。

- **按工具的实际路径判断是否过期，不能只比修改时间**：brew 安装的文件保留构建时间，可能早于旧缓存，升级后会一直用旧缓存。路径里含版本号，升级后一定会变。
- **每个 shell 的 fpath 要相同**：OMZ 把 fpath 记在补全缓存里，不一致就重建，多花约 0.3 秒。`brew shellenv` 会导出 `FPATH`，所以 `55-completions.zsh` 先去掉继承来的 OMZ 目录。
- **不缓存 `mise activate`**：它的输出含当前 PATH。它是剩余启动耗时里最大的一项，接受。
- **brew 安装的工具不生成补全**：它们自带的补全文件已经在 fpath 里。

## git 配置

`~/.config/git` 下的 `config`、`ignore`、`catppuccin.gitconfig` 都按普通文件纳入，不用模板。

- **凭据 helper**：写成 `!gh auth git-credential`，用 PATH 里的 `gh`，不写死 Homebrew 路径。
  - 局限：不加载 shell 环境的 GUI 程序和 launchd 任务找不到 `gh`，经 HTTPS 访问需要登录的 GitHub 仓库会失败。
- **不要有 `~/.gitconfig`**：它存在时，`git config --global` 会写进它，而不是纳入管理的 `~/.config/git/config`，它的设置还会覆盖后者。

## gh 配置

`~/.config/gh/config.yml` 按普通文件纳入，不用模板。`gh config set` 会保留注释，改动后可以直接 `re-add`。

- **遥测在配置文件里关**：不用环境变量 `GH_TELEMETRY`，它只在加载了 zsh 配置的进程里有效，GUI 程序调用 gh 时读不到。
- **不纳入 `hosts.yml`**：它是 `gh auth login` 生成的登录状态，每台机器各自登录。钥匙串不可用时，gh 会把令牌明文写进去，所以 `.chezmoiignore` 和 `.gitignore` 都排除了它。

## mise 配置

`~/.config/mise/config.toml` 按普通文件纳入，不用模板，`mise use -g` 改动后可以直接 `re-add`。

- **版本浮动，不加 lockfile**：全局版本只供日常使用，两台差几个小版本没有影响；加了 lockfile，每次升级都要多提交一个文件。需要固定版本的项目写在各自的 `mise.toml` 里。
- **`mise install` 手动执行**：写在 README 的复原流程里，chezmoi 不会自动运行它。
- **不在 `dot_zprofile` 里加 shims**：`mise activate` 只在交互式 shell 里执行，所以 `zsh -lc` 可能找不到 node、uv、pnpm，python3 和 dotnet 也不是 mise 的版本，接受这一点。加了 shims，`mac-mini` 上经 `zsh -lc` 执行的 Homebridge 维护命令（`hb-service`、`npm install -g`）会用错 Node。真有程序因为缺它而出错时，再重新考虑。
- **GitHub 令牌**：`credential_command` 通过 `gh auth token` 获取，因为 gh 把令牌存在系统钥匙串里，mise 读不到。

## Zed 配置

保留 Zed 作为 VS Code 之外的轻量编辑器。只纳入 `~/.config/zed/settings.json`，按普通文件，不用模板；在 Zed 界面里改设置会直接写进这个文件，之后 `re-add` 即可。

- **主题用自带的 One Dark**：和 VS Code 的 One Dark Pro 接近。不用终端那套 Catppuccin Mocha，免得多依赖一个第三方扩展。
- **不纳入 `prompts/`**：它是 Zed 的本地数据库。

## Hammerspoon 配置

`~/.config/hammerspoon` 下的 `.lua` 文件按普通文件纳入，不用模板。

- **配置路径靠系统偏好 `MJConfigFile` 指定**：Hammerspoon 默认读 `~/.hammerspoon`。这项偏好在新机器上手动设置，见 README；辅助功能权限本来就只能手动开，不值得为它维护一个脚本。
- **`hs` 命令由 brew 安装**：配置里不要调用 `hs.ipc.cliInstall`，它会创建同一个链接，和 brew 冲突。

## Rex 配置

`~/.config/rex` 下的 `init.lua` 和 `themes/Catppuccin Mocha` 按普通文件纳入，不用模板。改完 `init.lua` 执行 `rex config reload`。

- **主题文件和 Ghostty 自带的相同，仍然纳入**：这样 Rex 不依赖 Ghostty。Rex 不会自动读取它，导入时会把内容存进 App 偏好，所以改了文件要在 App 里删掉旧主题，再运行 `.tools/rex-settings` 重新导入（已有同名主题时它不会再导入）。
- **App 设置用 `.tools/rex-settings` 恢复**：字体、边距、主题等存在 App 偏好里，`init.lua` 目前管不了。脚本用 `rex` 的公开命令写入，要设的项和值都列在脚本里；改了 App 设置并想保留时，同步改脚本。
  - 不用 `defaults write`：键名没有文档，升级后可能失效。脚本只在写完后核对时读这些键名。
  - 不放进 `.chezmoiscripts`：它要求 Rex 开着并已打开 Remote Control，每次部署自动运行会失败，或覆盖在 App 里临时调过的设置。Remote Control 只能手动打开。
- **不自定义「按项目打开会话」的命令**：切换会话用自带的 ⌘K，新建用 ⌘N 再 `z` 进目录。按项目目录名匹配会话也不可靠，代理会按任务给会话改名（`--session-naming`）。
- **终端类型用 `xterm-rex`**：比通用的 `xterm-256color` 多声明了真彩色、彩色波浪下划线、同步刷新等能力。由 `rex terminfo setup` 安装，见 README；SSH 到没有这份定义的机器时，会自动改回 `xterm-256color`。它生成的 `~/.terminfo`、`~/.config/rex/ssh_config` 和记录远程主机的 `~/.config/rex/terminfo-hosts` 都不纳入，每台机器各自生成。

## Rime 配置

输入法用鼠须管加雾凇拼音。只纳入 `~/Library/Rime` 下的 `default`、`rime_ice`、`squirrel` 三个 `.custom.yaml`，按普通文件，不用模板。改完要重新部署鼠须管才生效。

- **方案和词库不纳入**：由 plum 下载到同一目录，用 `rime-ice` 更新，它不会改动 `.custom.yaml`。plum 手动克隆到 `~/.plum`，见 README；它只在更新词库时用到，不放进 `.chezmoiexternal.toml`。
- **不纳入 `my_phrase.txt`**：里面有证件号和邮箱，在机器之间手动复制。缺少它时只是没有这些短语。
- **不纳入 `*.userdb`、`installation.yaml`、`user.yaml`、`build/`**：分别是输入习惯记录、本机安装信息、状态和编译结果，都是自动生成的。
- **`.chezmoiignore` 和 `.gitignore` 都排除了 `my_phrase.txt` 和 `*.userdb`**：本机名单和 gitleaks 不一定认得出里面的内容。

## Claude Code 配置

用官方方式手动安装，不放进 Brewfile，因为它会自己更新。以下四个文件按普通文件纳入，不用模板：

- **`~/.claude/CLAUDE.md`**：全局指令，已确认可以公开。
- **`~/.claude/settings.json`**：权限、hook、插件和插件市场清单。Claude Code 也会改写它，`re-add` 前先看差异。路径写成 `~/` 开头，不写用户名。
- **`~/.claude/plugins/claude-hud-wrapper.sh` 和 `claude-hud/config.json`**：状态栏的定制脚本和显示布局。脚本直接运行插件缓存里的代码，所以 claude-hud 插件要装，但不用启用。

其余都不纳入：

- **`~/.claude` 里的其他内容**：会话和历史可能含任何粘贴过的内容，所以两层 ignore 都排除整个目录，只放行上面四个文件。新增要纳入的文件时，两边都要加放行规则。
- **`~/.claude.json`**：MCP 配置含明文 key，又会被频繁改写。
- **`RTK.md`、Rex 的技能**：由 `rtk init -g` 和 `rex skill setup` 生成，见 README。

## Codex 配置

用官方方式手动安装，不放进 Brewfile。`~/.codex` 里只纳入全局指令 `AGENTS.md`。RTK 初始化会写入带 Home 目录的绝对路径，用模板生成同一行，避免重复追加或提交用户名。命令输出的处理规则直接写在正文里，不依赖 Codex 展开 `@路径`。两层 ignore 都排除其余内容：

- **`config.toml`**：含 Context7 的明文 key 和用户名路径，桌面 App 也会往里写运行时配置。用模板去掉 key 的话，App 每次改写都要手动合并，不值得。要手动恢复的设置列在 README。
- **`RTK.md`、`hooks.json`**：由 `rtk init -g --codex` 和 `rex skill setup` 生成。
- **其余**：登录状态、会话、记忆和数据库。

## 其他 CLI 工具

- **agy**：Antigravity 的命令行工具，用官方脚本安装到 `~/.local/bin/agy`，不用 brew。安装器会改写 zsh 的入口文件，处理方法见 `AGENTS.md`「已知干扰」。Antigravity 桌面版不使用。
- **context7**：以远程 MCP 服务的方式接入 Claude Code 和 Codex。`ctx7` 命令只在接入时用一次，用 `npx` 临时运行，不固定安装。不纳入 `~/.config/context7`，里面是明文 API key，`.chezmoiignore` 和 `.gitignore` 都排除了它。两份 MCP 配置也含 key，每台机器各自运行 `ctx7 setup` 生成，不用 `op` 模板：`~/.claude.json` 会被 Claude Code 频繁改写，不适合由 chezmoi 管理。
- **fd**：只有全局忽略规则 `~/.config/fd/ignore`，按普通文件纳入。
- **fish**：不使用，也不安装，shell 只用 zsh。`~/.config/fish` 里只有 OrbStack、Grok 等工具自动写入的补全，不纳入；重新出现也不用管。
- **ha**：不纳入 `~/.config/ha`，里面只有 Home Assistant 的明文访问令牌，供另一个本地项目的脚本使用。`.chezmoiignore` 和 `.gitignore` 都排除了它。
- **jgit**：不纳入 `~/.config/jgit`，里面是自动生成的磁盘时间戳精度，只对本机有效。
- **micro**：默认编辑器，在 `dot_zprofile` 里设为 `EDITOR`。全部用默认设置，没有要纳入的配置文件。
- **mole**：不纳入 `~/.config/mole`，里面都是它自动生成的文件，每台机器各自生成。`purge_paths` 里不要有 `~/Library/CloudStorage`：`mo purge` 会清理云盘里的构建产物，删除会同步到其他设备。
- **NuGet**：不纳入 `~/.config/NuGet`，里面是自动生成的默认配置。以后添加私有源时，账号密码会写进去，所以 `.chezmoiignore` 和 `.gitignore` 都排除了它。
- **op**：和 1Password App 都由 Brewfile 安装，保留它是为了 Raycast 的 1Password 扩展和以后的密钥模板。登录用 App 集成，不用 `op account add`，这样用 Touch ID 解锁，不用另外维护一份登录；集成开关在新机器上手动打开，见 README。不纳入 `~/.config/op`，里面是自动生成的设备标识和登录状态，`.chezmoiignore` 和 `.gitignore` 都排除了它。
- **raycast**：由 Brewfile 安装。`~/.config/raycast` 里只有自动生成的扩展构建产物和缓存，不纳入；App 设置不迁移，每台机器各自设置。
- **swiftpm**：不纳入 `~/.config/swiftpm`，里面是自动生成的链接，指向 `~/Library` 下的缓存、配置和安全目录。
- **uv**：`~/.config/uv/uv.toml` 按普通文件纳入，只有一项：禁止自动下载 Python，因为 Python 由 mise 统一管理。uv 本身也由 mise 安装。PyPI 上的命令行工具写进 mise 配置（`pypi:` 后端），不用 `uv tool install`，这样新机器执行 `mise install` 就能装齐；本地项目的可编辑安装不纳入，随各自的项目维护。

## Home 目录里不纳入的目录

这些目录里没有要纳入的配置，丢了可以重新生成或重新登录。软件本身是否保留、怎么安装，不在这里定。

`.chezmoiignore` 和 `.gitignore` 默认排除 Home 目录下所有以 `.` 开头的条目，只放行已纳入的。不逐个列出要排除的目录，因为漏列时（如 `~/.ssh`、`~/.netrc`）没有任何提示。

可能含凭据或隐私：

- `~/.aspnet`：本机 HTTPS 开发证书，可能含私钥。
- `~/.cargo`：rustup 和它的命令链接；`cargo login` 会把令牌写进来。
- `~/.copilot`：Copilot 的会话和日志。
- `~/.docker`：OrbStack 生成的上下文和命令链接；钥匙串不可用时，`docker login` 会把凭据写进 `config.json`。
- `~/.dropbox`：同步数据库，含账户和设备信息。
- `~/.gemini`：Antigravity CLI 的会话和状态，设置里只有本机项目路径。
- `~/.gnupg`：GnuPG 只是 poppler 等软件的依赖，没有在用；这里默认会存私钥。
- `~/.grokbot`：Grok Bot 的状态和凭据。
- `~/.junie`：JetBrains Junie 的会话和日志。
- `~/.kube`：kubeconfig 会含集群凭据。
- `~/.m2`：Maven 的依赖缓存；`settings.xml` 可能写私服密码。
- `~/.nuget`：自动生成的默认源配置；添加私有源时会写入密码。
- `~/.ollama`：模型、日志和自动生成的 SSH 私钥。
- `~/.orbstack`：虚拟机状态、命令链接和自动生成的 SSH 私钥。
- `~/.trove`：微信聊天记录的解密库和密钥。它不能凭空重建，要靠微信的原始数据重新解密。
- `~/.vscode-shared`：VS Code 的状态数据库，可能存登录信息。

缓存或自动生成的数据：

- `~/.agent-browser`：下载的 Chrome。
- `~/.bun`、`~/.npm`：包缓存和日志。
- `~/.dotnet`：.NET SDK 的状态文件和全局工具。全局工具只有 `csharp-ls`，安装命令见 README，版本固定为和 mise 里的 .NET 8 配套使用的那个。
- `~/.mono`：Mono 的注册表状态。
- `~/.rustup`：Rust 工具链，由 mise 配置里的 `rust` 重新安装。
- `~/.sonar`、`~/.sonarlint`：IntelliJ 的 SonarLint 插件生成的标识和遥测。
- `~/.swiftpm`：自动生成的链接，指向 `~/Library` 下的目录。
- `~/.vscode`：主要是扩展。VS Code 的设置和扩展用它自带的「设置同步」，不由 chezmoi 管理：`settings.json` 里有数据库服务器地址和账户名。`argv.json` 不参与同步，要改的两项见 README。

## 密钥与提交

- **密钥**：用 chezmoi 模板配合 1Password CLI（`op`）读取，不用 age 或 gpg 加密文件，因为不想再额外管理一把私钥。加第一个密钥模板时，要同步修改复原流程：先装好并登录 `op`，否则 `chezmoi diff` 会因为模板渲染不出来而失败。
- **不开 chezmoi 的 `git.autoCommit` 和 `autoPush`**：每次提交都要先人工检查。
- **作者邮箱**：已确认可以公开。
