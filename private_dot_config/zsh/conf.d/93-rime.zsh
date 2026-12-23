# Rime Ice（雾凇拼音）更新与重新部署

# 默认完整更新方案、lua 和词库，不动 *.custom.yaml 和 my_phrase.txt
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
