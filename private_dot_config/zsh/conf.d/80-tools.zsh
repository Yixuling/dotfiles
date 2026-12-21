# 外部工具的 shell 集成与补全缓存

export MICRO_TRUECOLOR=1

# bat 作为 MANPAGER（继承 BAT_THEME，man 页与终端主题统一）；无 bat 时不设置，避免 man 报 "bat: command not found"
if command -v bat >/dev/null 2>&1; then
  export MANPAGER="sh -c 'col -bx | bat -l man -p'"
  export MANROFFOPT="-c"  # 防止 groff 输出 ANSI 颜色码干扰 bat 渲染
fi

# pnpm 本体由 mise 托管，这里只负责 pnpm add -g 的全局安装目录及其 PATH 接入
export PNPM_HOME="$HOME/Library/pnpm"
path=("$PNPM_HOME/bin" $path)

# dotnet tool install -g 的安装目录；这些工具运行时靠 mise activate 设置的 DOTNET_ROOT 找到 .NET
path+=("$HOME/.dotnet/tools")

command -v mise >/dev/null 2>&1 && eval "$(mise activate zsh)"
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"
[[ "$TERM" != dumb ]] && command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

# 补全脚本的输出不随会话变化，每次启动现场生成纯属浪费（实测 mole 一项 94ms），缓存到文件
# 只在工具二进制比缓存新（升级后）时重新生成；:A 解析符号链接，确保 brew 升级能被检测到
_cache_completion() {
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/completions/$1.zsh"
  shift
  command -v "$1" >/dev/null 2>&1 || return 0
  if [[ ! -s "$cache" || "${$(command -v "$1"):A}" -nt "$cache" ]]; then
    mkdir -p "${cache:h}" && "$@" > "$cache" 2>/dev/null
  fi
  # 编译为字节码，source 时 zsh 自动优先加载 .zwc，跳过大文件逐行解析（此前实测 mole/uv/uvx 三个缓存合计 30ms → 2.4ms）
  # .zwc 缺失需显式判断：zsh 的 -nt 要求两侧文件都存在（不同于 bash，右侧缺失时恒为假）
  # -R 读入内存而非 mmap，避免缓存重生成覆盖文件时的边界情况
  [[ ! -s "$cache.zwc" || "$cache" -nt "$cache.zwc" ]] && zcompile -R -- "$cache" 2>/dev/null
  source "$cache"
}

_cache_completion mole mole completion zsh
# mise activate 后 mise 是 shell 函数，command -v 解析不到文件，故这里传二进制绝对路径；补全依赖 usage（mise 托管）
_cache_completion mise "$HOME/.local/bin/mise" completion zsh
_cache_completion uv uv generate-shell-completion zsh
_cache_completion uvx uvx --generate-shell-completion zsh
_cache_completion yq yq completion zsh
# pnpm、bun 由 mise 托管，须在上方 mise activate 之后才能被 command -v 找到
_cache_completion pnpm pnpm completion zsh
_cache_completion bun bun completions zsh
unset -f _cache_completion
