# Catppuccin Mocha 配色：LS_COLORS、bat、eza 和 zsh-syntax-highlighting
# 须在 60-plugins.zsh 之前：那里的补全配色读取 LS_COLORS，高亮插件加载时读取 ZSH_HIGHLIGHT_HIGHLIGHTERS

# 用 vivid 生成 LS_COLORS，eza、fd 和补全列表都用它
# 目录色从 vivid 的 blue 换成 lavender（#b4befe）
# 替换原条目而不是在末尾追加：同一类型有多条时，各程序取第一条还是最后一条不一定相同
_generate_ls_colors() {
  local colors
  local -a entries
  colors=$(vivid generate catppuccin-mocha) || return
  entries=("${(@s.:.)colors}")
  entries=("${(@)entries/#di=*/di=0;38;2;180;190;254}")
  print -r -- "export LS_COLORS=${(qq)${(j.:.)entries}}"
}
_source_cached ls-colors vivid _generate_ls_colors
unset -f _generate_ls_colors

export BAT_THEME="Catppuccin Mocha"
# 手册说默认会读 ~/.config/eza，但 macOS 上实测（0.23.5）不设这个变量就不加载主题
export EZA_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/eza"

[[ -r "$ZSH_CONFIG_DIR/themes/catppuccin_mocha-zsh-syntax-highlighting.zsh" ]] &&
  source "$ZSH_CONFIG_DIR/themes/catppuccin_mocha-zsh-syntax-highlighting.zsh"

# 在主题上覆盖 autodirectory：改用下划线
typeset -gA ZSH_HIGHLIGHT_STYLES # 主题文件缺失时也要先声明为关联数组，否则下面的赋值会报错
ZSH_HIGHLIGHT_STYLES[autodirectory]='fg=#fab387,underline'
