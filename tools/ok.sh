#!/bin/bash
# ok.sh: compile check that fails when a script does not parse (use: ./ok.sh && tests)
o=$(IMP=$IMP /home/user/dz-tools/okc.sh 2>&1 | grep -v cpu-note); if echo "$o" | grep -q "ERROR\|Error"; then echo "$o" | tail -${1:-8}; exit 1; fi
