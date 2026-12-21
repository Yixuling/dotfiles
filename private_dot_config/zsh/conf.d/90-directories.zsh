# 命名目录（~dev、~proj 等）与 cd 搜索路径

hash -d dev="$HOME/Developer"
hash -d proj="$HOME/Projects"
hash -d dl="$HOME/Downloads"
hash -d doc="$HOME/Documents"
hash -d note="$HOME/Notes"

hash -d cfg="${XDG_CONFIG_HOME:-$HOME/.config}"

# 配合 AUTO_CD，在任意位置直接敲项目名即可进入（如 some-project → ~/Projects/some-project）
# 当前目录优先于 cdpath，同名时不会跳错；(N-/) 剔除不存在的目录
typeset -U cdpath
cdpath=($HOME/{Developer,Projects}(N-/))
