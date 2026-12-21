# 历史文件位置、容量、去重、写入时机和密钥过滤

HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history" # 不 export，避免子进程里的 bash 等沿用它
[[ -d "${HISTFILE:h}" ]] || mkdir -p "${HISTFILE:h}"

HISTSIZE=60000           # 须大于 SAVEHIST：差值是 HIST_EXPIRE_DUPS_FIRST 保存重复条目的缓冲（见 zshparam）
SAVEHIST=50000
HIST_STAMPS="yyyy-mm-dd" # 仅影响 history 命令显示的日期格式

# EXTENDED_HISTORY / HIST_EXPIRE_DUPS_FIRST / HIST_IGNORE_SPACE / HIST_VERIFY 由 OMZ lib/history.zsh 设置
setopt INC_APPEND_HISTORY_TIME # 命令结束后立即追加；用 _TIME 变体才能记录真实耗时（INC_APPEND_HISTORY 在命令开始时写入，耗时恒为 0）
setopt HIST_FCNTL_LOCK         # 用 fcntl 系统锁替代默认 ad-hoc 锁；多个 pane 并发追加时更不易损坏
setopt HIST_IGNORE_ALL_DUPS    # 相同命令只保留最新一条
setopt HIST_REDUCE_BLANKS

# 整行匹配任一模式的命令不写入历史，避免 export XXX_TOKEN=... 把密钥明文留在历史文件里（区分大小写）
HISTORY_IGNORE='(*TOKEN=*|*SECRET=*|*PASSWORD=*|*API_KEY=*)'
