# 历史记录工具：delh 交互删除，noh / yoh 暂停和恢复记录；历史的容量、去重等设置在 30-history.zsh

# 把 HISTFILE 读进调用方的 entries 数组，每个元素是一条命令；只供 delh 使用
_delh_read() {
  local line raw buf=''
  # 在子进程里读，避免当前进程关闭同一文件的描述符时释放 fcntl 锁
  raw=$(command cat -- "$HISTFILE") || return 1
  entries=()

  # 物理行 → 逻辑条目：多行命令在历史文件中以行尾 \ 续行存储，
  # 按物理行删除会把多行条目拦腰截断，先折叠再操作
  for line in "${(@f)raw}"; do
    [[ -n "$line$buf" ]] || continue # 空文件也会读出一个空行；多行命令中间的空行要保留
    if [[ -n "$buf" ]]; then buf+=$'\n'"$line"; else buf="$line"; fi
    [[ "$line" == *\\ ]] && continue
    entries+=("$buf")
    buf=''
  done
  [[ -n "$buf" ]] && entries+=("$buf")
  return 0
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

  local -a entries indexes targets
  local i entry tmp reply selected fd

  _delh_read || return 1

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

  # 只在确认后持有与 HIST_FCNTL_LOCK 相同的锁，等待期间文件可能被替换
  for i in "${indexes[@]}"; do targets[i]="${entries[i]}"; done
  zmodload zsh/system || return 1
  zsystem flock -t 3 -f fd "$HISTFILE" || {
    echo "Cannot lock history file." >&2
    return 1
  }
  {
    [[ /dev/fd/$fd -ef "$HISTFILE" ]] || { echo "History changed, retry." >&2; return 1; }
    _delh_read || return 1
    # 允许其他会话追加。倒序逐条核对再删除，避免误删同一秒内的相同命令
    for i in ${(On)indexes}; do
      [[ "${entries[i]}" == "${targets[i]}" ]] || { echo "History changed, retry." >&2; return 1; }
      entries[i]=()
    done

    tmp=$(mktemp "${HISTFILE}.tmp.XXXXXXXX") || return 1
    { (( ${#entries} == 0 )) || print -r -- "${(@F)entries}" } >| "$tmp" || return 1
    mv -f -- "$tmp" "$HISTFILE" || return 1
  } always {
    zsystem flock -u $fd
    [[ -z "$tmp" ]] || rm -f -- "$tmp"
  }

  # 清空内存历史再从文件重新加载，确保当前 shell 立即生效
  local _hs=$HISTSIZE
  HISTSIZE=0
  HISTSIZE=$_hs
  fc -R "$HISTFILE"

  echo "History entries deleted."
}

# 暂停当前 session 的历史记录：命令不写入 HISTFILE，恢复后也不会补写；↑ 键仍可翻到
# 靠 30-history.zsh 的 _history_filter 生效。不能用 unset HISTFILE：恢复后 zsh 会把暂停期间的命令补写进去
noh() {
  if (( ${_history_paused:-0} )); then
    echo "Already paused." >&2
    return 1
  fi
  typeset -g _history_paused=1
  echo "History recording paused."
}

# 恢复当前 session 的历史记录
yoh() {
  if (( ! ${_history_paused:-0} )); then
    echo "History recording is not paused." >&2
    return 1
  fi
  unset _history_paused
  echo "History recording resumed."
}
