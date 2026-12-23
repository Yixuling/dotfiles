# 外部工具的环境变量、PATH、shell 集成和补全；_source_cached 见 init.zsh

# ---- 查看与编辑 ----

export MICRO_TRUECOLOR=1

# bat 作为 MANPAGER（继承 BAT_THEME，man 页与终端主题统一）；无 bat 时不设置，避免 man 报 "bat: command not found"
if command -v bat >/dev/null 2>&1; then
  export MANPAGER="sh -c 'col -bx | bat -l man -p'"
  export MANROFFOPT="-c"  # 防止 groff 输出 ANSI 颜色码干扰 bat 渲染
fi

# ---- 全局包的 PATH ----

# pnpm 本体由 mise 托管，这里只负责 pnpm add -g 的全局安装目录及其 PATH 接入
export PNPM_HOME="$HOME/Library/pnpm"
path=("$PNPM_HOME/bin" $path)

# dotnet tool install -g 的安装目录；这些工具运行时靠 mise activate 设置的 DOTNET_ROOT 找到 .NET
path+=("$HOME/.dotnet/tools")

# ---- shell 集成 ----

# 须在上面的 PATH 之后，这样 mise 管理的版本优先；也须在下面的补全之前，否则找不到 mise 安装的工具
command -v mise >/dev/null 2>&1 && eval "$(mise activate zsh)"

_source_cached zoxide zoxide zoxide init zsh
# starship init zsh 只输出一行再次调用 starship 的代码，--print-full-init 才是完整内容
[[ "$TERM" != dumb ]] && _source_cached starship starship starship init zsh --print-full-init

# ---- 补全 ----

# 只列 mise 本身和它安装的工具；brew 安装的自带补全文件，由 compinit 加载，不用在这里生成
# 依赖 mise 安装的 usage；mise activate 会定义同名函数，用 command 直接运行程序本身
_source_cached mise-completion mise command mise completion zsh
_source_cached uv-completion   uv   uv generate-shell-completion zsh
_source_cached uvx-completion  uvx  uvx --generate-shell-completion zsh
_source_cached pnpm-completion pnpm pnpm completion zsh
_source_cached bun-completion  bun  bun completions zsh
