# 自定义补全目录：放 _xxx 补全文件，或指向别处的符号链接
# 须排在 60-plugins 之前：compinit 由 OMZ 在那里触发，fpath 晚于它设置就不会被扫到
fpath=("$ZSH_CONFIG_DIR/completions" $fpath)
