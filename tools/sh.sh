#!/bin/bash
# sh.sh out.png cols names... -> contact sheet of test screenshots (names without the s_ prefix), overwrites the sheet
S=/tmp/claude-0/s/467002195843/scratchpad; o=$1; c=$2; shift 2; f=""; for i in "$@"; do f="$f $S/s_$i.jpg"; done; python3 /home/user/dz-tools/sheet.py $S/$o $c $f
