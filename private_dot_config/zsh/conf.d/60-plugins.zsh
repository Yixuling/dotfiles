# OMZ 插件与 zsh-autosuggestions、fzf-tab 的设置；加载 OMZ，并在加载后覆盖其两处默认值（SHARE_HISTORY、WORDCHARS）

# OMZ 和第三方插件由 chezmoi 克隆、更新（源目录的 .chezmoiexternal.toml），增删第三方插件时两处同步改：
#   Aloxaf/fzf-tab  zsh-users/zsh-autosuggestions  zsh-users/zsh-syntax-highlighting  zsh-users/zsh-history-substring-search
# 顺序有约束（见各插件 README）：fzf-tab 须先于会包装 widget 的插件（如 zsh-autosuggestions）；
# zsh-history-substring-search 须在 zsh-syntax-highlighting 之后
# 刻意不启用 brew 插件：其 PATH、fpath 设置与 ~/.zprofile 的 brew shellenv 重复，别名也用不到
plugins=(
  git
  macos
  extract
  fzf-tab
  zsh-autosuggestions
  zsh-syntax-highlighting
  zsh-history-substring-search
)

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#6c7086' # 低对比度灰
ZSH_AUTOSUGGEST_STRATEGY=(history)           # 只从历史生成建议，保持轻量（即插件默认值）
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=80           # 输入过长时停止建议，避免粘贴大段文本时卡顿
ZSH_AUTOSUGGEST_MANUAL_REBIND=1              # 关闭每次 precmd 重绑定 widget（插件集固定时是纯开销），官方称对性能提升明显

# 关闭原生补全菜单，让 fzf-tab 接管 Tab
zstyle ':completion:*' menu no
zstyle ':completion:*:descriptions' format '[%d]'                              # 显示补全分组标题
[[ -n "$LS_COLORS" ]] && zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS} # 复用 LS_COLORS 的文件类型颜色

zstyle ':fzf-tab:*' use-fzf-default-opts yes # 复用 FZF_DEFAULT_OPTS 的外观
zstyle ':fzf-tab:*' switch-group '<' '>'
zstyle ':fzf-tab:*' fzf-flags '--height=60%' # 补全弹窗高度，覆盖全局 40%
# 选目录时弹窗高度和预览宽度与 zi、rp 一致；更具体的规则会整条取代上面那条
zstyle ':fzf-tab:complete:(cd|z):*' fzf-flags '--height=40%' '--preview-window=right,30%'

# fzf-tab 预览；输出不是终端，--icons=auto 不会显示图标，所以用 always
if command -v eza >/dev/null 2>&1; then
  zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always --icons=always -- "$realpath"'
  zstyle ':fzf-tab:complete:z:*' fzf-preview 'eza -1 --color=always --icons=always -- "$realpath"'
else
  zstyle ':fzf-tab:complete:cd:*' fzf-preview 'command ls -1 -- "$realpath"'
  zstyle ':fzf-tab:complete:z:*' fzf-preview 'command ls -1 -- "$realpath"'
fi

zstyle ':fzf-tab:complete:(kill|ps):argument-rest' fzf-preview \
  '[[ "$group" == "[process ID]" ]] && ps -p "$word" -o command='

zstyle ':fzf-tab:complete:git-*:argument-rest' fzf-preview \
  'GIT_PAGER=cat git help "$word" 2>/dev/null | col -bx | head -50'

# 关闭 OMZ 自带的更新检查，更新由 chezmoi 负责，提醒见 95-update-reminder.zsh；须在加载 OMZ 之前设置
zstyle ':omz:update' mode disabled

source "$ZSH/oh-my-zsh.sh"

# OMZ 的 lib/history.zsh 无条件 setopt share_history，与 30-history 的 INC_APPEND_HISTORY_TIME 互斥且胜出
# （历史在命令开始时写入，耗时恒为 0），加载后显式关掉，恢复真实耗时记录与各会话独立追加
unsetopt SHARE_HISTORY

# OMZ 的 lib/completion.zsh 无条件执行 WORDCHARS=''，会覆盖更早的设置，故在加载后设置
WORDCHARS='*?_-.[]~=&;!#$%^(){}<>'  # 去掉 /，让路径按 / 分段跳词
