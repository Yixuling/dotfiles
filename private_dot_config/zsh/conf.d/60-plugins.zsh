# OMZ 和插件：先设置，再加载 OMZ，最后改回被 OMZ 覆盖的两项

# ---- 插件列表 ----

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

# ---- 自动建议（zsh-autosuggestions）----

# 低对比度灰
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#6c7086'
# 只从历史生成建议，保持轻量（即插件默认值）
ZSH_AUTOSUGGEST_STRATEGY=(history)
# 输入过长时停止建议，避免粘贴大段文本时卡顿
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=80
# 不在每次显示提示符时重新绑定 widget；插件固定不变时，重新绑定只有开销
ZSH_AUTOSUGGEST_MANUAL_REBIND=1

# ---- 补全界面（fzf-tab）----

# 关闭原生补全菜单，让 fzf-tab 接管 Tab
zstyle ':completion:*' menu no
# 显示补全分组标题
zstyle ':completion:*:descriptions' format '[%d]'
# 复用 LS_COLORS 的文件类型颜色
[[ -n "$LS_COLORS" ]] && zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}

# 复用 FZF_DEFAULT_OPTS 的外观
zstyle ':fzf-tab:*' use-fzf-default-opts yes
# 用 < 和 > 切换补全分组
zstyle ':fzf-tab:*' switch-group '<' '>'
# 补全弹窗高度，覆盖全局的 40%
zstyle ':fzf-tab:*' fzf-flags '--height=60%'
# 选目录时弹窗高度和预览宽度与 zi、rp 一致；更具体的规则会整条取代上面那条
zstyle ':fzf-tab:complete:(cd|z):*' fzf-flags '--height=40%' '--preview-window=right,30%'

# ---- 补全预览（fzf-tab）----

# 目录：列出内容。预览的输出不是终端，--icons=auto 不会显示图标，所以用 always
if command -v eza >/dev/null 2>&1; then
  zstyle ':fzf-tab:complete:(cd|z):*' fzf-preview 'eza -1 --color=always --icons=always -- "$realpath"'
else
  zstyle ':fzf-tab:complete:(cd|z):*' fzf-preview 'command ls -1 -- "$realpath"'
fi

# 进程：显示完整命令行
zstyle ':fzf-tab:complete:(kill|ps):argument-rest' fzf-preview \
  '[[ "$group" == "[process ID]" ]] && ps -p "$word" -o command='

# git：分支、标签等显示最近的提交，文件显示未提交的改动，子命令显示手册
# 上下文名是 git 而不是 git-<子命令>：在用的是 Homebrew 的 git 自带的补全，不是 zsh 自带的那份
# 它给出的分支名末尾带空格，先去掉
zstyle ':fzf-tab:complete:git:*' fzf-preview '
  item=${word% }
  if git rev-parse --verify --quiet "$item^{commit}" >/dev/null; then
    git log --oneline --decorate --color=always -20 "$item" --
  elif [[ -e "$item" ]]; then
    git diff --color=always HEAD -- "$item"
  else
    git help "$item" 2>/dev/null | col -bx | head -50
  fi'

# ---- 加载 OMZ ----

# 关闭 OMZ 自带的更新检查，更新由 chezmoi 负责，提醒见 95-update-reminder.zsh；须在加载 OMZ 之前设置
zstyle ':omz:update' mode disabled

source "$ZSH/oh-my-zsh.sh"

# ---- 加载后改回 ----

# OMZ 会打开 SHARE_HISTORY，它和 30-history.zsh 的 INC_APPEND_HISTORY_TIME 互斥，会让耗时恒为 0
# 关掉它，恢复真实的耗时记录，各会话的历史也互不混入
unsetopt SHARE_HISTORY

# OMZ 会清空 WORDCHARS。这里的值去掉了 /，让路径按 / 分段跳词
WORDCHARS='*?_-.[]~=&;!#$%^(){}<>'
