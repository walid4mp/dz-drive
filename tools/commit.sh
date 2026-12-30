#!/bin/bash
# commit.sh "message": sync, check that nothing private or huge goes in, commit and push the working branch
set -e; bash /home/user/dz-tools/sync.sh; cd /home/user/dz-drive; git add -A
if git diff --cached --name-only --diff-filter=AM | grep -iE "keystore|password|\.parquet|\.npy|\.pkl|\.log$|\.apk|\.tif|csv.gz|/gob/"; then echo "STOP: raw or private file"; exit 1; fi
big=$(git diff --cached --name-only --diff-filter=AM -z | xargs -0 -r du -k | awk '$1>40000'); [ -z "$big" ] || { echo "STOP big: $big"; exit 1; }
git commit -qm "$1

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01REvZCeBXejoABNgDpu4qw3"; timeout 90 git push -q -u origin claude/pro-driving-2 2>&1 | grep -v "^remote:" || true; git status -sb | head -1; git log --oneline | head -1
