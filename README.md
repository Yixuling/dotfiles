# dotfiles

用 [chezmoi](https://www.chezmoi.io/) 管理的个人 Mac 配置：一套 zsh 环境、终端和 CLI 工具的配置，以及 brew 软件清单。

[包含什么](#包含什么) • [新机器复原](#新机器复原) • [日常维护](#日常维护) • [常用命令和快捷键](#常用命令和快捷键) • [仓库结构](#仓库结构)

> [!IMPORTANT]
> 这是按我自己的习惯写的配置，git 配置里还有我的用户名和邮箱。建议挑需要的部分复制，不要直接整套部署。

## 包含什么

| 类别 | 内容 |
|---|---|
| Shell | zsh、[Oh My Zsh](https://ohmyz.sh/) 和 4 个第三方插件、[Starship](https://starship.rs/) 提示符、fzf、zoxide |
| 终端 | [Ghostty](https://ghostty.org/)、[Rex](https://www.superlogical.com/rex)，配色都是 Catppuccin Mocha |
| 命令行工具 | git（用 delta 显示差异）、gh、eza、fd |
| 语言运行时 | [mise](https://mise.jdx.dev/) 管理 Node.js、Python、Java、.NET、Rust 等；uv 只用 mise 装的 Python |
| 输入法 | [鼠须管](https://rime.im/)和[雾凇拼音](https://github.com/iDvel/rime-ice)的外观、按键和候选定制 |
| 编码代理 | [Claude Code](https://code.claude.com/docs) 的全局指令、设置和状态栏，Codex 的全局指令 |
| 桌面 | [Hammerspoon](https://www.hammerspoon.org/) 窗口快捷键、[Zed](https://zed.dev/) 编辑器 |
| 软件清单 | [Brewfile](private_dot_config/homebrew/Brewfile.tmpl)，按用途分组，每项都有说明 |

各项选择的理由见 [docs/plan.md](docs/plan.md)。

## 新机器复原

适用于 Apple 芯片的 Mac。

### 准备工具

1. 安装 [Homebrew](https://brew.sh/)，并执行安装器最后提示的 `shellenv` 命令，确认当前 shell 能找到 `brew`。
1. 安装 chezmoi 和 gh，登录 GitHub（推送时要用）：

   ```sh
   brew install chezmoi gh
   gh auth login
   ```

   问是否用 GitHub 凭据认证 Git（Authenticate Git with your GitHub credentials）时选 No：部署后的 git 配置已经包含这项，选 Yes 会多生成一个 `~/.gitconfig`，盖过部署的配置。

1. 用[官方脚本](https://mise.jdx.dev/installing-mise.html)安装 mise，位置须是默认的 `~/.local/bin/mise`。

### 部署配置

1. 把仓库克隆到任意目录，在仓库里初始化，按提示输入机器名：

   ```sh
   git clone https://github.com/Yixuling/dotfiles.git
   cd dotfiles
   chezmoi init --source "$PWD"
   ```

1. 检查会覆盖哪些现有文件，确认后部署：

   ```sh
   chezmoi diff
   chezmoi apply
   ```

   `apply` 会克隆 Oh My Zsh 和插件，再按 Brewfile 安装缺少的软件。有的软件安装时要输入管理员密码。中途失败时，处理后重新执行 `chezmoi apply`。

1. 安装 mise 管理的语言运行时和工具：

   ```sh
   ~/.local/bin/mise install
   ```

1. 开一个新终端，安装 C# 语言服务器，Claude Code 的 C# 插件要用：

   ```sh
   dotnet tool install -g csharp-ls --version 0.16.0
   ```

### 设置系统和 App

这些设置不在配置文件里，要手动完成。

1. 用 Touch ID 代替输入 `sudo` 密码。写在 `sudo_local` 里，系统更新后仍然保留：

   ```sh
   sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local
   ```

1. 打开 1Password 并登录，在「设置 → 开发者」里打开「与 1Password CLI 集成」，然后验证，能列出账户即可：

   ```sh
   op account list
   ```

   macOS 询问是否允许终端访问其他 App 的数据时，点允许。没有这项权限，`op` 读不到 1Password 的设置，会误报 `No accounts configured`。仍然没有账户时，执行 `op --debug vault list`，看有没有 `operation not permitted`。

1. 让 Hammerspoon 读取 `~/.config` 下的配置（它默认读 `~/.hammerspoon`）：

   ```sh
   defaults write org.hammerspoon.Hammerspoon MJConfigFile "$HOME/.config/hammerspoon/init.lua"
   ```

   然后打开 Hammerspoon，授予辅助功能权限，并勾选登录时启动。

1. 从[官网](https://www.superlogical.com/rex)下载安装 Rex（Homebrew 里没有）。快捷键已随 `init.lua` 部署，其余设置存在 App 里，要在 Settings 中手动设：

   | 位置 | 设置 |
   |---|---|
   | General > Client Info | 打开 Remote Control，AI 代理用 `rex` 命令控制 App（如切换会话）时要用 |
   | Interface > Appearance | Color scheme 选 Dark |
   | Themes > Import Theme | 导入 `~/.config/rex/themes/Catppuccin Mocha`（文件对话框里按 ⌘⇧G 输入路径），再把 Dark theme 设成它 |
   | Interface > Padding | Padding X、Padding Y 都是 12 |
   | Terminal > Typography | Terminal font 选 Maple Mono NF CN，Font size 13，Line height 增加 10% |
   | Terminal > Cursor | Cursor style 选竖线（bar） |
   | Terminal > Keyboard | Option key 设为只有左 Option 当 Alt |
   | Terminal > Selection | 打开 Copy on selection |

   再安装 Rex 的终端类型 `xterm-rex`，它会在 `~/.ssh/config` 顶部加一行 `Include`。装完新开的终端才会用上：

   ```sh
   rex terminfo setup
   ```

1. 安装输入法方案。鼠须管已由 Brewfile 安装，雾凇拼音要用 [plum](https://github.com/rime/plum) 下载。打开新终端执行（`rime-ice` 是部署后的 zsh 配置里的函数）：

   ```sh
   git clone --depth 1 https://github.com/rime/plum.git ~/.plum
   rime-ice
   ```

   然后在「系统设置 → 键盘 → 输入法」里添加鼠须管，列表里没有时先注销再登录。外观和按键等定制已随 `~/Library/Rime/*.custom.yaml` 部署。自定义短语 `my_phrase.txt` 含个人信息，不在仓库里，要从旧机器用隔空投送复制到 `~/Library/Rime/`，再执行一次 `rime-ice` 生效。

   以后更新方案和词库，也是执行 `rime-ice`。

1. 打开 VS Code，登录并打开「设置同步」，设置和扩展会自动恢复。再执行命令面板里的「首选项: 配置运行时参数」，在打开的 `argv.json` 里设置中文界面、关闭崩溃上报：

   ```json
   "locale": "zh-cn",
   "enable-crash-reporter": false
   ```

1. 装好 Claude Code 后，生成 rtk 的说明文件，接入 Rex，并安装状态栏用的 claude-hud 插件（状态栏脚本直接运行它，不用启用）：

   ```sh
   rtk init -g --auto-patch
   rex skill setup --session-naming
   claude plugin marketplace add jarrodwatts/claude-hud
   claude plugin install claude-hud@claude-hud
   claude plugin disable claude-hud@claude-hud
   ```

   执行后看一遍 `chezmoi diff`：这些命令可能改写已部署的 `~/.claude/settings.json`。

1. 装好 Codex 后，生成 rtk 的说明文件，接入 Rex，并安装插件：

   ```sh
   rtk init -g --codex
   rex skill setup --session-naming
   codex plugin marketplace add tw93/Waza
   codex plugin marketplace add tw93/kami
   codex plugin marketplace add mattpocock/skills
   codex plugin marketplace add kepano/obsidian-skills
   codex plugin add waza@waza
   codex plugin add kami@kami
   codex plugin add mattpocock-skills@mattpocock
   codex plugin add obsidian@obsidian-skills
   ```

   再在 `~/.codex/config.toml` 里设置模型和状态栏，`model` 按当时的最新型号填：

   ```toml
   model_reasoning_effort = "medium"

   [tui]
   status_line = ["model-with-reasoning", "current-dir", "context-used", "five-hour-limit", "weekly-limit"]
   ```

1. 装好 Claude Code 和 Codex 后，给它们接入 Context7（查库文档的 MCP 服务），按提示登录，接入方式选 MCP：

   ```sh
   npx ctx7@latest setup
   ```

### 收尾

1. 启用提交前检查，并创建 `.git/info/denylist`，每行写一个不能公开的个人标识（用户名路径、私有仓库名）：

   ```sh
   git config core.hooksPath .githooks
   ```

1. 开一个新的 login shell 验证。如果 shell 起不来，用 `zsh -f` 进去排查。

## 日常维护

- **更新**：`chezmoi update -R`，同时更新 dotfiles、Oh My Zsh 和插件。超过 14 天没更新时，开终端会提示。
- **新增 brew 软件**：在源目录的 `private_dot_config/homebrew/Brewfile.tmpl` 里加一行，执行 `chezmoi apply` 安装，再提交推送。另一台执行 `chezmoi update` 就会装上。只执行 `brew install` 不会同步。
- **升级 brew 软件**：`brew upgrade`。chezmoi 只安装缺少的，不升级，也不卸载。
- **检查 brew 软件是否装齐**：`brew bundle check --global --no-upgrade --verbose`。
- **新增 mise 工具**：`mise use -g <工具>`，再执行 `chezmoi re-add ~/.config/mise/config.toml`，提交推送。另一台执行 `chezmoi update` 后，再执行 `mise install` 装上。
- **升级 mise 工具**：`mise upgrade`，在配置写明的版本范围内升级。版本不写进仓库，两台各自升级。mise 本身用 `mise self-update` 升级。
- **修改配置**：直接改 Home 目录里的文件，看过 `chezmoi diff` 后执行 `chezmoi re-add <文件>`，再提交推送。模板（`.tmpl`）要改源目录里的，再执行 `chezmoi apply`。

> [!WARNING]
> 这是公开仓库，推送后的内容会永久留在 git 历史里。hook 会拦下密钥和名单里的个人标识，其余内容要在提交前自己看一遍。

## 常用命令和快捷键

| 命令 | 作用 |
|---|---|
| `z <关键词>`、`zi` | 按使用频率跳转目录；`zi` 打开选择界面，按 Ctrl-D 删除记录 |
| `dev`、`proj`、`notes` `[子目录]` | 进入 `~/Developer`、`~/Projects`、`~/Notes` 或其子目录，不存在就创建 |
| `cs [参数]` | 进入 `~/Projects/_scratch` 并启动 Claude Code，参数原样传给 `claude` |
| `els`、`ell`、`ela`、`etree` | 用 eza 列目录：简洁、详细、含隐藏文件、树形 |
| `delh` | 选择并删除历史记录 |
| `noh`、`yoh` | 暂停、恢复当前会话的历史记录，暂停期间的命令不会写入历史文件 |
| `rime-ice` | 更新雾凇拼音的方案和词库，并重新部署鼠须管 |

| 快捷键 | 位置 | 作用 |
|---|---|---|
| Ctrl-R、Ctrl-T | zsh | 搜索历史、选择文件 |
| ↑ / ↓ | zsh | 只翻找包含已输入内容的历史 |
| ⌘⌥` | 全局 | 打开或收起 Ghostty 快速终端 |
| ⌃⌥C | 全局 | 把当前窗口设为 1080×800 并居中 |

## 仓库结构

源文件名按 chezmoi 的规则对应到 Home 目录，比如 `private_dot_config/` 对应 `~/.config/`，`private_Library/` 对应 `~/Library/`。

```text
.
├── dot_zshrc、dot_zprofile   # zsh 入口和登录环境
├── dot_claude/               # Claude Code 的全局指令、设置和状态栏
├── dot_codex/                # Codex 的全局指令
├── private_dot_config/       # 各工具的配置
│   ├── homebrew/             # brew 软件清单
│   └── zsh/conf.d/           # zsh 配置，按编号顺序加载
├── private_Library/          # Rime 输入法的定制
├── .chezmoiexternal.toml     # Oh My Zsh 和插件的来源
├── .chezmoiscripts/          # 按 Brewfile 安装软件的脚本
├── .githooks/                # 提交和推送前的检查
├── .tools/                   # 对比配置、隔离试验等维护脚本
├── AGENTS.md                 # 给编码代理的维护说明
└── docs/plan.md              # 决策和理由
```
