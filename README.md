# dotfiles

用 [chezmoi](https://www.chezmoi.io/) 管理的个人 Mac 配置，包含 shell、终端和 CLI 工具的配置，以及 brew 软件清单。Oh My Zsh 及其插件由 chezmoi 克隆和更新。

设计决策和理由见 [docs/plan.md](docs/plan.md)。

## 新机器复原

1. 安装 [Homebrew](https://brew.sh/)，并执行安装器最后提示的 `shellenv` 命令，确认当前 shell 能找到 `brew`。
1. 安装 chezmoi 和 gh，登录 GitHub（推送时要用）：

   ```sh
   brew install chezmoi gh
   gh auth login
   ```

   问是否用 GitHub 凭据认证 Git（Authenticate Git with your GitHub credentials）时选 No：部署后的 git 配置已经包含这项，选 Yes 会多生成一个 `~/.gitconfig`，盖过部署的配置。

1. 用[官方脚本](https://mise.jdx.dev/installing-mise.html)安装 mise，位置须是默认的 `~/.local/bin/mise`。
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
   | General > Client Info | 打开 Remote Control，`rp` 切换会话要用 |
   | Interface > Appearance | Color scheme 选 Dark |
   | Themes > Import Theme | 导入 `~/.config/rex/themes/Catppuccin Mocha`（文件对话框里按 ⌘⇧G 输入路径），再把 Dark theme 设成它 |
   | Interface > Padding | Padding X、Padding Y 都是 12 |
   | Terminal > Typography | Terminal font 选 Maple Mono NF CN，Font size 13，Line height 增加 10% |
   | Terminal > Cursor | Cursor style 选竖线（bar） |
   | Terminal > Keyboard | Option key 设为只有左 Option 当 Alt |
   | Terminal > Selection | 打开 Copy on selection |

1. 装好 Claude Code 和 Codex 后，给它们接入 Context7（查库文档的 MCP 服务），按提示登录，接入方式选 MCP：

   ```sh
   npx ctx7@latest setup
   ```

1. 启用提交前检查，并创建 `.git/info/denylist`，每行写一个不能公开的个人标识（用户名路径、私有仓库名）：

   ```sh
   git config core.hooksPath .githooks
   ```

1. 开一个新的 login shell 验证。如果 shell 起不来，用 `zsh -f` 进去排查。

## 日常

- **更新**：`chezmoi update -R`，同时更新 dotfiles、Oh My Zsh 和插件。超过 14 天没更新时，开终端会提示。
- **新增 brew 软件**：在源目录的 `private_dot_config/homebrew/Brewfile.tmpl` 里加一行，执行 `chezmoi apply` 安装，再提交推送。另一台执行 `chezmoi update` 就会装上。只执行 `brew install` 不会同步。
- **升级 brew 软件**：`brew upgrade`。chezmoi 只安装缺少的，不升级，也不卸载。
- **检查 brew 软件是否装齐**：`brew bundle check --global --no-upgrade --verbose`。
- **新增 mise 工具**：`mise use -g <工具>`，再执行 `chezmoi re-add ~/.config/mise/config.toml`，提交推送。另一台执行 `chezmoi update` 后，再执行 `mise install` 装上。
- **升级 mise 工具**：`mise upgrade`，在配置写明的版本范围内升级。版本不写进仓库，两台各自升级。
