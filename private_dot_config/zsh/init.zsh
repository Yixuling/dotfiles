# 按文件名顺序加载 conf.d/*.zsh，编号即加载顺序：
#   10–55  环境变量、选项、配色、fzf、补全目录，须在 OMZ 之前
#   60     加载 OMZ 和插件
#   70–95  按键、外部工具、函数、别名、更新提醒，须在 OMZ 之后

# 本配置的根目录，取自本文件所在位置，供 conf.d 引用 themes/、completions/ 等，不必各处重复拼路径
ZSH_CONFIG_DIR="${${(%):-%x}:A:h}"

export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="" # 提示符由 Starship 接管，不加载 OMZ 主题

# 加载工具生成的 zsh 代码，并缓存到文件，避免每次启动都运行一遍工具；供 conf.d 使用，加载完即删除
# 用法：_source_cached <缓存名> <工具名> <生成命令...>；没装该工具时跳过
# 只能缓存不随会话变化的输出：mise activate 的输出含当前 PATH，不能用
_source_cached() {
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/init/$1.zsh" bin="${commands[$2]:A}"
  shift 2
  [[ -n "$bin" ]] || return 0

  # 重新生成的条件：工具的实际路径（brew、mise 的路径含版本号）或生成命令变了，或工具被原地更新
  # 不能只比修改时间：brew 安装的文件保留构建时间，可能比旧缓存还早，升级后会一直用旧缓存
  local key="$bin ${functions[$1]:-$*}"
  if [[ ! -s "$cache" || ! -r "$cache.key" || "$(<"$cache.key")" != "$key" || "$bin" -nt "$cache" ]]; then
    mkdir -p "${cache:h}"
    # 先写临时文件再替换：生成失败时保留旧缓存，同时打开多个终端也不会读到写了一半的内容
    if "$@" > "$cache.$$" 2>/dev/null && [[ -s "$cache.$$" ]]; then
      mv -f -- "$cache.$$" "$cache"
      print -r -- "$key" > "$cache.key"
      zcompile -R -- "$cache" 2>/dev/null # 编译成字节码，source 时自动优先使用，省去解析大文件
    else
      rm -f -- "$cache.$$"
    fi
  fi
  [[ -s "$cache" ]] && source "$cache"
}

for _conf in "$ZSH_CONFIG_DIR"/conf.d/*.zsh(N); do
  source "$_conf"
done
unset _conf
unset -f _source_cached
