# Rex 项目会话切换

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
