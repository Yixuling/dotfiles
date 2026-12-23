# 自定义补全目录：放 _xxx 补全文件，或指向别处的符号链接
# 须排在 60-plugins 之前：compinit 由 OMZ 在那里触发，fpath 晚于它设置就不会被扫到

# brew shellenv 导出了 FPATH，在 zsh 里再开 zsh 会继承 OMZ 加过的目录
# 先去掉它们，让每个 shell 的 fpath 都相同；否则 OMZ 认为补全缓存过期，重建一次约 0.3 秒
typeset -U fpath FPATH
fpath=("$ZSH_CONFIG_DIR/completions" ${fpath:#$ZSH/*})
