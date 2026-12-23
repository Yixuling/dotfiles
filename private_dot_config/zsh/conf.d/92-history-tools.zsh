# 历史记录工具：delh 交互删除，noh / yoh 暂停和恢复记录；历史的容量、去重等设置在 30-history.zsh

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

  # umask 077：新文件会取代历史文件，权限要保持 600，不让其他用户读到
  (
    umask 077
    { (( ${#kept} == 0 )) || print -r -- "${(@F)kept}" } >| "$tmp"
  ) || {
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
