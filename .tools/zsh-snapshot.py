#!/usr/bin/env python3
"""导出 zsh 交互式 login shell 的行为快照，用于改 zsh 配置前后做 diff。

用法：python3 -I .tools/zsh-snapshot.py > /tmp/before.txt
      加 --time 只测启动耗时（秒）；加 --term 指定 TERM，Rex 里是 xterm-rex

在 env -i 的干净环境里通过 pty 启动 zsh：没有 tty 时 70-bindings.zsh 的 fzf 段会被跳过，
而 Bash 工具等非终端环境下 script(1) 会报 tcgetattr 错误，故用 pty.fork()。
"""
import argparse
import os
import pty
import select
import sys
import time

DUMP = r"""
print '## setopt'; setopt
print '## alias'; alias; print '## galias'; alias -g
print '## bindkey'; bindkey
print '## zstyle'; zstyle -L
print '## hashd'; hash -d
print '## path'; print -l $path
print '## fpath'; print -l $fpath
print '## cdpath'; print -l $cdpath
print '## funcs'; print -l ${(ok)functions} | grep -v '^_'
print '## conf.d 函数内容'
zmodload zsh/parameter
for f in ${(ok)functions}; do
  [[ "${functions_source[$f]}" == "$ZSH_CONFIG_DIR"/* ]] && functions -- "$f"
done
print '## env'
for v in ${(ok)parameters[(R)*export*]}; do
  case $v in
    STARSHIP_SESSION_KEY | __MISE_*) ;; # 会话内部状态，配置没变也会变
    LS_COLORS) print -rl -- "LS_COLORS:" ${(s.:.)LS_COLORS} ;; # 每个条目一行，方便 diff
    *) print -r -- "$v=${(P)v}" ;;
  esac
done
print '## vars'
for v in HISTFILE HISTSIZE SAVEHIST WORDCHARS ZSH_COMPDUMP zshaddhistory_functions ZSH_CONFIG_DIR \
  ${(k)parameters[(I)ZSH_AUTOSUGGEST*]}; do
  print -r -- "$v=${(P)v}"
done
print '## highlight'; print -r -- "$ZSH_HIGHLIGHT_HIGHLIGHTERS"; print -rl -- ${(kv)ZSH_HIGHLIGHT_STYLES} | paste - - | sort
"""


def run(script: str, term: str) -> str:
    env = {
        "HOME": os.environ["HOME"],
        "USER": os.environ["USER"],
        "LOGNAME": os.environ["USER"],
        "TERM": term,
        "SHELL": "/bin/zsh",
        "PATH": "/usr/bin:/bin:/usr/sbin:/sbin",
    }
    pid, fd = pty.fork()
    if pid == 0:
        os.execve("/bin/zsh", ["zsh", "-lic", script], env)
    out = b""
    while True:
        try:
            ready, _, _ = select.select([fd], [], [], 30)
            if not ready:
                break
            data = os.read(fd, 65536)
            if not data:
                break
            out += data
        except OSError:  # 子进程退出后读 pty 会得到 EIO
            break
    os.waitpid(pid, 0)
    return out.decode("utf-8", "replace").replace("\r", "")


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--time", action="store_true", help="只测启动耗时")
    ap.add_argument("--term", default="xterm-256color", help="TERM 的值")
    opts = ap.parse_args()
    if opts.time:
        start = time.perf_counter()
        run("exit", opts.term)
        print(f"{time.perf_counter() - start:.3f}")
    else:
        sys.stdout.write(run(DUMP, opts.term))
