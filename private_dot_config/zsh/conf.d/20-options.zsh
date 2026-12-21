# zsh 行为选项与 OMZ 开关。下列选项由 OMZ 设置，这里不重复：
#   lib/directories.zsh: AUTO_CD AUTO_PUSHD PUSHD_IGNORE_DUPS
#   lib/completion.zsh:  COMPLETE_IN_WORD ALWAYS_TO_END AUTO_MENU，关闭 MENU_COMPLETE 和 FLOW_CONTROL
#   lib/misc.zsh:        INTERACTIVE_COMMENTS
# 刻意不启用 EXTENDED_GLOB（未加引号的 HEAD^、URL 里的 # 会被当通配而报错）和 PATH_DIRS（带 / 的命令名也搜索 PATH）
# WORDCHARS 须在 OMZ 加载后设置（OMZ 会无条件清空它），见 60-plugins.zsh

setopt PUSHD_SILENT
setopt NO_BEEP

DISABLE_AUTO_TITLE="true" # 不让 OMZ 自动改终端标题
HYPHEN_INSENSITIVE="true" # 补全时将 - 和 _ 视为可互换
