# 交互式 shell 的环境变量；登录时一次性设置的 PATH 前置、EDITOR 等在 ~/.zprofile

# PATH 去重：嵌套 shell 不读 .zprofile，需在此再声明，后续 path=(...) 追加才能去重
typeset -U path PATH

export LESS='-R -F -X -i -M --mouse --wheel-lines=3'
export LESSHISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/less/history"
[[ -d "${LESSHISTFILE:h}" ]] || mkdir -p "${LESSHISTFILE:h}" # 先判存在，避免每次启动都 fork mkdir（下同）

# OMZ 默认把补全缓存放在主目录（~/.zcompdump-*），这里挪进 XDG 缓存目录
export ZSH_COMPDUMP="${XDG_CACHE_HOME:-$HOME/.cache}/oh-my-zsh/zcompdump-${HOST%%.*}-${ZSH_VERSION}"
[[ -d "${ZSH_COMPDUMP:h}" ]] || mkdir -p "${ZSH_COMPDUMP:h}"
