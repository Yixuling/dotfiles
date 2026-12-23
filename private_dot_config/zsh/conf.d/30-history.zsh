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

# 含密钥的命令和 noh 暂停期间的命令不写入历史文件，↑ 键在当前会话里仍能翻到
# 不用 HISTORY_IGNORE：它区分大小写。按常见写法识别，拿不准时在命令前加空格或先执行 noh
_history_filter() {
  # 返回 2：只留在内存里，不写入文件
  (( ${_history_paused:-0} )) && return 2
  setopt localoptions extendedglob # 下面的 ## 表示一个或多个
  case "${(L)1}" in
    # 变量赋值和 --xxx=：FOO_TOKEN=、DB_PASS=、--password=、OPENAI_KEY=
    *(token|secret|password|passwd|pwd|_key|api-key|apikey)=*) return 2 ;;
    # 按完整单词排除 BYPASS 和 COMPASS，仍拦截 DBPASS、MYSQLPASS 等
    (*[^a-z0-9]|)([a-z0-9]#pass~bypass~compass)=*) return 2 ;;
    # JSON 请求体中的凭据
    *\"(password|token|access_token|client_secret|api_key)\"[[:space:]]#:*) return 2 ;;
    # 用空格分隔的参数：--password xxx
    *--(token|secret|password|passwd|api[-_]key|access[-_]token|auth[-_]token|client[-_]secret)[[:space:]]*) return 2 ;;
    # HTTP 认证头：Authorization: xxx、x-api-key: xxx、PRIVATE-TOKEN: xxx
    *(bearer\ |authorization:|[-_](key|token):)*) return 2 ;;
    # 网址里的密码：postgres://用户:密码@主机
    *://[^/[:space:]]##:[^/[:space:]]##@*) return 2 ;;
    # 常见令牌的固定开头：GitHub、GitLab、Anthropic、OpenAI、Slack
    *(gh[opsu]_|github_pat_|glpat-|sk-ant-|sk-proj-|xox[bp]-)*) return 2 ;;
    # 密码参数没有明显特征的命令，单独列出
    *curl[[:space:]](*[[:space:]]|)(-[a-z]#u[[:blank:]]#|--user[[:blank:]=]##)[^[:space:]]##:[^[:space:]]*) return 2 ;;
    *user-secrets\ set\ *) return 2 ;;
  esac
  # sqlcmd 的 -P 和 -p 含义不同，保留大小写并检查参数边界
  [[ "$1" == *sqlcmd[[:space:]]* && "$1" == *[[:space:]]-P* ]] && return 2
  return 0
}
zshaddhistory_functions+=(_history_filter)
