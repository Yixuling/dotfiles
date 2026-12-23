# 历史文件位置、容量、去重、写入时机和密钥过滤

# ---- 位置与容量 ----

# 不 export，避免子进程里的 bash 等沿用它
HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history"
[[ -d "${HISTFILE:h}" ]] || mkdir -p "${HISTFILE:h}"

# HISTSIZE 须大于 SAVEHIST：差值是 HIST_EXPIRE_DUPS_FIRST 保存重复条目的缓冲（见 zshparam）
HISTSIZE=60000
SAVEHIST=50000

# 只影响 history 命令显示的日期格式
HIST_STAMPS="yyyy-mm-dd"

# ---- 写入与去重 ----

# EXTENDED_HISTORY、HIST_EXPIRE_DUPS_FIRST、HIST_IGNORE_SPACE、HIST_VERIFY 由 OMZ 的 lib/history.zsh 设置，这里不重复

# 命令结束后立即追加。不用 INC_APPEND_HISTORY：它在命令开始时写入，耗时恒为 0
setopt INC_APPEND_HISTORY_TIME
# 用系统的 fcntl 锁，多个终端同时追加时更不易损坏
setopt HIST_FCNTL_LOCK
# 相同命令只保留最新一条
setopt HIST_IGNORE_ALL_DUPS
# 去掉命令里多余的空格
setopt HIST_REDUCE_BLANKS

# ---- 密钥过滤 ----

# 整行匹配任一模式的命令不写入历史，避免 export XXX_TOKEN=... 把密钥明文留在历史文件里（区分大小写）
HISTORY_IGNORE='(*TOKEN=*|*SECRET=*|*PASSWORD=*|*API_KEY=*)'
