# veh.sh ids  -> contact sheet a.png (front/rear per id)
cd /home/user/dz-drive-game; SET=cars IDS=$1 /home/user/dz-tools/run.sh v3.tscn 50 "" 12; cd /tmp/claude-0/s/467002195843/scratchpad; f=""; for i in ${1//,/ }; do f="$f w_${i}_f.png w_${i}_r.png"; [ -n "$ALL" ] && f="$f w_${i}_s.png w_${i}_n.png"; done; python3 /home/user/dz-tools/sheet.py a.png 2 $f
