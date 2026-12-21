# 按文件名顺序加载 conf.d/*.zsh，编号即加载顺序；OMZ 在 60-plugins.zsh 里加载，ZSH 路径须先于它设置

# 本配置的根目录，取自本文件所在位置，供 conf.d 引用 themes/、completions/ 等，不必各处重复拼路径
ZSH_CONFIG_DIR="${${(%):-%x}:A:h}"

export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="" # 提示符由 Starship 接管，不加载 OMZ 主题

for _conf in "$ZSH_CONFIG_DIR"/conf.d/*.zsh(N); do
  source "$_conf"
done
unset _conf
