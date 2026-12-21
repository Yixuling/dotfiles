# fzf 快捷键与 ↑/↓ 历史子串搜索的绑定；须在 OMZ 插件加载后执行

# 仅在真实终端里加载 fzf 官方快捷键（Ctrl-T、Ctrl-R）
if [[ -o interactive && -t 0 && -t 1 ]]; then
  _fzf_base="${HOMEBREW_PREFIX:-/opt/homebrew}/opt/fzf"
  [[ -r "$_fzf_base/shell/key-bindings.zsh" ]] &&
    source "$_fzf_base/shell/key-bindings.zsh"

  # 禁用 Alt-C 目录跳转，用 z + Tab（zoxide + fzf-tab）替代
  bindkey -r "^[c"

  unset _fzf_base
fi

# zsh-history-substring-search：输入部分命令后按 ↑/↓，只在包含该内容的历史条目里翻找
# 终端发送方向键有两种序列，两组都绑定，各种终端环境下行为才一致：
#   ^[[A / ^[[B  普通模式，绝大多数终端的默认
#   ^[OA / ^[OB  application 模式，SSH 等场景会切换到这个
bindkey '^[[A' history-substring-search-up
bindkey '^[OA' history-substring-search-up
bindkey '^[[B' history-substring-search-down
bindkey '^[OB' history-substring-search-down
