S=/tmp/claude-0/s/467002195843/scratchpad; o=(); for n in "$@"; do o+=($S/s_$n.jpg); done; python3 /home/user/dz-tools/sheet.py $S/a.png 2 "${o[@]}"
