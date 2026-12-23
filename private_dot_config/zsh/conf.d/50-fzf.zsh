# fzf 外观与 Ctrl-T / Ctrl-R 行为；FZF_DEFAULT_OPTS 也被 fzf-tab 复用（见 60-plugins.zsh 的 use-fzf-default-opts）

# 底部浮层 40% 高，输入框在上，圆角边框；配色 Catppuccin Mocha
# 不加 --ansi：输入不带颜色时只会拖慢搜索；fzf-tab 需要它，会自己加上
_fzf_opts=(
  --height=40%
  --layout=reverse
  --border=rounded
  --info=inline-right
  '--color=bg+:#313244,bg:#1E1E2E,spinner:#F5E0DC,hl:#F38BA8'
  '--color=fg:#CDD6F4,header:#F38BA8,info:#CBA6F7,pointer:#F5E0DC'
  '--color=marker:#B4BEFE,fg+:#CDD6F4,prompt:#CBA6F7,hl+:#F38BA8'
  '--color=selected-bg:#45475A'
  '--color=border:#6C7086,label:#CDD6F4'
)

export FZF_DEFAULT_OPTS="${(j: :)_fzf_opts}"
unset _fzf_opts

# zi（zoxide 的交互选择）：预览换成 eza，和 z + Tab、rp 一致；右侧占 30%，给左边的路径多留宽度
# 设置后 zoxide 不再用自带选项，也不读 FZF_DEFAULT_OPTS，所以带上上面的外观，并补回它自带的行为选项
# --no-sort 保持按常用程度排序；--keep-right 在路径过长时优先显示末尾；{2..} 是路径，第一列是分数
if command -v eza >/dev/null 2>&1; then
  export _ZO_FZF_OPTS="$FZF_DEFAULT_OPTS
    --exact --no-sort --cycle --keep-right --tabstop=1 --exit-0
    --bind=ctrl-z:ignore,btab:up,tab:down
    --preview-window=right,30%
    --preview 'eza -1 --color=always --icons=always -- {2..}'"
fi

# 用 fd 列文件（含隐藏文件，排除 .git），Ctrl-T 复用同一条命令
if command -v fd >/dev/null 2>&1; then
  export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
fi

# Ctrl-T：只选文件，用 bat 预览前 200 行；Ctrl-/ 切换预览位置
if command -v bat >/dev/null 2>&1; then
  export FZF_CTRL_T_OPTS="
    --preview 'bat --style=numbers --color=always --line-range=:200 -- {}'
    --preview-window=right,55%,border-left
    --bind 'ctrl-/:change-preview-window(right,55%,border-left|down,45%,border-top|hidden)'"
fi

# Ctrl-R：隐藏历史编号列（fzf 的历史行格式是 编号<TAB>命令），底部预览显示完整命令
export FZF_CTRL_R_OPTS="
  --prompt='history> '
  --delimiter='\t'
  --with-nth=2..
  --preview='printf %s {2..}'
  --preview-window=down,4,border-top,wrap
  --bind='ctrl-/:toggle-preview'
  --header='Ctrl-/ toggle preview'"
