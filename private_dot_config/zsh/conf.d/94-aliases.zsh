# 别名：eza 系列列目录命令，以及用 bat 高亮 --help 输出

# eza：e 前缀 + 原生命令名，不遮蔽任何原生命令，名字自带对应原生用法的语意
if command -v eza >/dev/null 2>&1; then
  alias els='eza --icons=auto'
  alias ell='eza -l --icons=auto --git'
  alias ela='eza -la --icons=auto --git'
  alias etree='eza --tree --level=2 --icons=auto' # 加 --level=N 可调深度
fi

# 高亮 --help 输出（bat README 官方配方，与 80-tools 的 MANPAGER 配套，统一 man 与 --help 的高亮）
# 全局别名在命令行任意位置展开，故只挂几乎专用于求助语义的 --help；-h 会误伤 df -h / du -h 等 human-readable 用法
if command -v bat >/dev/null 2>&1; then
  alias -g -- --help='--help 2>&1 | bat --language=help --style=plain'
fi
