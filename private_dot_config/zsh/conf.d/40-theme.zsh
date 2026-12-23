# Catppuccin Mocha 配色：LS_COLORS、bat、eza 和 zsh-syntax-highlighting
# 须在 60-plugins.zsh 之前：那里的补全配色读取 LS_COLORS，高亮插件加载时读取 ZSH_HIGHLIGHT_HIGHLIGHTERS

# 缓存 vivid 生成的 LS_COLORS，避免每次启动都 fork vivid；重新生成的条件同 80-tools.zsh 的补全缓存
_vivid_cache="${XDG_CACHE_HOME:-$HOME/.cache}/vivid/ls_colors"
if command -v vivid >/dev/null 2>&1 &&
   [[ ! -s "$_vivid_cache" || "${$(command -v vivid):A}" -nt "$_vivid_cache" ]]; then
  mkdir -p "${_vivid_cache:h}"
  vivid generate catppuccin-mocha > "$_vivid_cache"
fi
if [[ -f "$_vivid_cache" ]]; then
  _ls_colors=("${(@s.:.)$(<"$_vivid_cache")}")
  # 目录色从 vivid 的 blue 换成 lavender（#b4befe），eza、fd 和补全列表都用它
  # 替换原条目而不是在末尾追加：同一类型有多条时，各程序取第一条还是最后一条不一定相同
  _ls_colors=("${(@)_ls_colors/#di=*/di=0;38;2;180;190;254}")
  export LS_COLORS="${(j.:.)_ls_colors}"
fi
unset _vivid_cache _ls_colors

export BAT_THEME="Catppuccin Mocha"
# 手册说默认会读 ~/.config/eza，但 macOS 上实测（0.23.5）不设这个变量就不加载主题
export EZA_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/eza"

[[ -r "$ZSH_CONFIG_DIR/themes/catppuccin_mocha-zsh-syntax-highlighting.zsh" ]] &&
  source "$ZSH_CONFIG_DIR/themes/catppuccin_mocha-zsh-syntax-highlighting.zsh"

# 在主题上覆盖 autodirectory：改用下划线
typeset -gA ZSH_HIGHLIGHT_STYLES # 主题文件缺失时也要先声明为关联数组，否则下面的赋值会报错
ZSH_HIGHLIGHT_STYLES[autodirectory]='fg=#fab387,underline'
