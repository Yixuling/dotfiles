# 自定义函数：目录创建跳转、Claude Code 入口、Rex 项目会话切换、历史交互删除与暂停、Rime Ice 更新与重新部署

# 进入或创建目录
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

# rp = rex project：切到项目的 Rex 会话，没有就在项目目录新建（会话名取目录名）
# rp 无参数时用 fzf 从 ~/Projects、~/Developer 选；参数可以是项目名或目录路径
# 项目列表规则和 Rex 的 ⌘O（~/.config/rex/init.lua）相同，要一起改
# 需要 Rex App 开启 Remote Control 才能切换显示；关着时只创建会话并打印 ID
rp() {
  command -v rex >/dev/null 2>&1 || { echo "rp: rex not found" >&2; return 1; }
  local dir
  if [[ -z "$1" ]]; then
    dir=$(print -rl -- $HOME/{Projects,Developer}/*(N-/) | fzf --prompt='project> ' \
      --delimiter=/ --with-nth=-2.. --preview-window=right,30% --preview 'eza -1 --color=always --icons=always -- {}') || return
  elif [[ -d "$1" ]]; then
    dir="${1:A}"
  else
    local base
    for base in "$HOME/Projects" "$HOME/Developer"; do
      [[ -d "$base/$1" ]] && { dir="$base/$1"; break; }
    done
    [[ -n "$dir" ]] || { echo "rp: no project named $1 in ~/Projects or ~/Developer" >&2; return 1; }
  fi

  local label="${dir:t}" sid
  sid=$(rex ls --json | jq -r --arg l "$label" '.sessions[] | select(.label == $l) | .session_id' | head -n1)
  if [[ -z "$sid" ]]; then
    sid=$(rex new "$label" -c "$dir" --json | jq -er '.session_id') || return
    echo "rp: created session $label"
  fi

  # 选显示当前 pane 的 App；不在 Rex 里时退回唯一的 App 客户端
  local client
  client=$(rex client ls ${REX_BLOCK:+-s "$REX_BLOCK"} --json |
    jq -r '[.clients[] | select(.info.kind == "app")][0].client_id // empty')
  if [[ -n "$client" ]]; then
    rex -C "$client" do session.select session_id="$sid"
  else
    echo "rp: no Rex app connected; session $sid is ready"
  fi
}

# 使用 fzf 删除已经写入 HISTFILE 的历史记录
delh() {
  [[ -n "$HISTFILE" && -r "$HISTFILE" ]] || {
    echo "History file not found: $HISTFILE" >&2
    return 1
  }

  command -v fzf >/dev/null 2>&1 || {
    echo "fzf not found" >&2
    return 1
  }

  # 不先 fc -W：INC_APPEND_HISTORY_TIME 已把本会话命令逐条追加进 HISTFILE，
  # 而 fc -W 会用内存历史整体覆盖文件，丢掉其他会话在本会话启动后追加的条目

  local -a raw entries selected indexes kept
  local i line entry tmp reply buf

  raw=("${(@f)$(<"$HISTFILE")}")

  # 物理行 → 逻辑条目：多行命令在历史文件中以行尾 \ 续行存储，
  # 按物理行删除会把多行条目拦腰截断，先折叠再操作
  buf=''
  for line in "${raw[@]}"; do
    if [[ -n "$buf" ]]; then buf+=$'\n'"$line"; else buf="$line"; fi
    [[ "$line" == *\\ ]] && continue
    entries+=("$buf")
    buf=''
  done
  [[ -n "$buf" ]] && entries+=("$buf")

  (( ${#entries} > 0 )) || {
    echo "History is empty." >&2
    return 1
  }

  selected=$(
    for (( i = 1; i <= ${#entries}; i++ )); do
      entry="${entries[i]}"

      # 兼容 EXTENDED_HISTORY: : timestamp:duration;command
      [[ "$entry" == ': '*';'* ]] && entry="${entry#*;}"

      # 多行条目展平为单行显示，续行符替换为 ⏎ 标记
      entry="${entry//\\$'\n'/ ⏎ }"

      print -r -- "$i"$'\t'"$entry"
    done |
      # HISTFILE 中非 ASCII 字节经 zsh metafy 转义（0x83 + byte^0x20），显示前还原
      LC_ALL=C perl -pe 's/\x83(.)/chr(ord($1) ^ 0x20)/ge' |
      fzf --tac --no-sort --multi --prompt='history delete> '
  ) || return

  indexes=("${(@f)$(print -r -- "$selected" | cut -f1)}")

  (( ${#indexes} > 0 )) || return 1

  print -r "The following ${#indexes} history entries will be deleted:"
  print -r -- "$selected" | cut -f2-
  print

  read "reply?Confirm delete? [y/N] "
  [[ "$reply" == [Yy] ]] || return 1

  for (( i = 1; i <= ${#entries}; i++ )); do
    (( ${indexes[(Ie)$i]} )) && continue
    kept+=("${entries[i]}")
  done

  tmp="${HISTFILE}.tmp.$$"

  {
    (( ${#kept} > 0 )) && print -r -- "${(@F)kept}"
  } >| "$tmp" || {
    rm -f -- "$tmp"
    return 1
  }

  mv -f -- "$tmp" "$HISTFILE" || {
    rm -f -- "$tmp"
    return 1
  }

  # 清空内存历史再从文件重新加载，确保当前 shell 立即生效
  local _hs=$HISTSIZE
  HISTSIZE=0
  HISTSIZE=$_hs
  fc -R "$HISTFILE"

  echo "History entries deleted."
}

# 暂停当前 session 的历史记录（命令不再写入 HISTFILE；↑ 键仍可导航内存历史）
noh() {
  if [[ -n "${_HISTFILE_SAVED+x}" ]]; then
    echo "Already paused." >&2
    return 1
  fi
  [[ -n "$HISTFILE" ]] || {
    echo "HISTFILE is not set." >&2
    return 1
  }
  _HISTFILE_SAVED="$HISTFILE"
  unset HISTFILE
  echo "History recording paused."
}

# 恢复当前 session 的历史记录
yoh() {
  if [[ -z "${_HISTFILE_SAVED+x}" ]]; then
    echo "History recording is not paused." >&2
    return 1
  fi
  [[ -n "$_HISTFILE_SAVED" ]] || {
    echo "Saved HISTFILE path is empty, cannot restore." >&2
    unset _HISTFILE_SAVED
    return 1
  }
  HISTFILE="$_HISTFILE_SAVED"
  unset _HISTFILE_SAVED
  echo "History recording resumed."
}

# Rime Ice 工具：默认完整更新方案、lua 和词库，不动 *.custom.yaml 和 my_phrase.txt
rime-ice() (
  set -e
  local plum="$HOME/.plum"
  [[ -d "$plum" ]] || {
    echo "plum not found: $plum" >&2
    return 1
  }
  local recipe="${1:-iDvel/rime-ice:others/recipes/full}" # 默认完整更新；只更新词库：传 iDvel/rime-ice:others/recipes/all_dicts
  cd -- "$plum"
  bash rime-install "$recipe"

  # plum 只复制文件，不会重新部署；退出再启动鼠须管才能可靠地重新部署（--reload 有时会被忽略）
  local app="/Library/Input Methods/Squirrel.app"
  if [[ -x "$app/Contents/MacOS/Squirrel" ]]; then
    "$app/Contents/MacOS/Squirrel" --quit
    sleep 1
    open -g "$app"
  fi
)
