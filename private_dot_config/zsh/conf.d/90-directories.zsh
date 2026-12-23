# 目录跳转：命名目录、cd 搜索路径、进入或创建目录、zi 交互选择

# ---- 命名目录（~dev、~proj 等）----

hash -d dev="$HOME/Developer"
hash -d proj="$HOME/Projects"
hash -d dl="$HOME/Downloads"
hash -d doc="$HOME/Documents"
hash -d note="$HOME/Notes"

hash -d cfg="${XDG_CONFIG_HOME:-$HOME/.config}"

# ---- cd 搜索路径 ----

# 配合 AUTO_CD，在任意位置直接敲项目名即可进入（如 some-project → ~/Projects/some-project）
# 当前目录优先于 cdpath，同名时不会跳错；(N-/) 剔除不存在的目录
typeset -U cdpath
cdpath=($HOME/{Developer,Projects}(N-/))

# ---- 进入或创建目录 ----

goto() {
  [[ -n "$1" ]] || {
    echo "Usage: goto <base-dir> [sub-dir]" >&2
    return 1
  }

  local base="${1:A}"
  local dest="${2:+$base/$2}"
  dest="${dest:-$base}"

  mkdir -p -- "$dest" && cd -- "$dest"
}

# 常用目录（带参数时进入子目录，不存在则创建，如 dev foo / notes 2026）
# 只为需要「创建」语义的目录建函数；纯浏览型目录用 zoxide（z down）或命名目录（~dl）
dev()     { goto "$HOME/Developer" "$1"; }
proj()    { goto "$HOME/Projects"  "$1"; }
notes()   { goto "$HOME/Notes"     "$1"; }

# 琐事入口：跳到 scratch 并启动 Claude Code，参数透传（cs --continue 接上次会话）
cs() { cd -- "$HOME/Projects/_scratch" && claude "$@" }

# ---- zi：从 zoxide 记录里交互选择 ----

# 替换 zoxide 自带的 zi，加上 Ctrl-D 删除记录（只删记录，不动目录）；外观见 50-fzf.zsh 的 _ZO_FZF_OPTS
# 不能只给自带的 zi 绑定按键：它打开时读入全部记录，选中后整份写回，刚删的会恢复；这里让 query 先列完退出
if command -v zoxide >/dev/null 2>&1; then
  zi() {
    local line
    line=$(zoxide query --list --score -- "$@" |
      FZF_DEFAULT_OPTS="${_ZO_FZF_OPTS:-$FZF_DEFAULT_OPTS}" fzf --nth=2.. --header='Ctrl-D 删除记录' \
        --bind='ctrl-d:execute-silent(zoxide remove {2..})+exclude') || return
    builtin cd -- "/${line#*/}" # 行格式是「分数 绝对路径」
  }
fi
