#!/bin/bash
# Step 6 webkit: push one job's staged pictures to the orphan branch step6/shots-webkit (<run>/<job>/) and its staged
# data to this tester's own branch (Testing/webkit-data/<run>/<job>/, a [skip ci] commit). Uses the job's GITHUB_TOKEN only.
# Usage: push.sh SHOTS_STAGE DATA_STAGE RUN_FOLDER JOB
set -u
SHOTS="$1"; DATA="$2"; RUNF="$3"; JOB="$4"
SB="step6/shots-webkit"; TB="step6/test-webkit"
URL="https://x-access-token:${GITHUB_TOKEN}@github.com/${GITHUB_REPOSITORY}.git"
gitid() { git config user.name "github-actions[bot]"; git config user.email "41898282+github-actions[bot]@users.noreply.github.com"; }

# 1. pictures, orphan branch
if [ -d "$SHOTS" ] && [ -n "$(ls -A "$SHOTS" 2>/dev/null)" ]; then
  W="$RUNNER_TEMP/push-shots-$JOB"; rm -rf "$W"; mkdir -p "$W/$RUNF/$JOB"; cp -R "$SHOTS"/. "$W/$RUNF/$JOB/"
  cd "$W"; git init -q; gitid; git remote add origin "$URL"
  ok=0
  for i in 1 2 3 4 5 6; do
    if git fetch -q --depth 1 origin "refs/heads/$SB" 2>/dev/null; then git reset -q FETCH_HEAD; fi
    git add -A "$RUNF"; git commit -q -m "Shots $RUNF $JOB" || true
    if git push -q origin "HEAD:refs/heads/$SB"; then echo "S6W pushed shots $SB $RUNF/$JOB"; ok=1; break; fi
    echo "S6W shots push failed, try $i"; sleep 20
  done
  [ "$ok" = 1 ] || echo "S6W shots push refused"
  cd - >/dev/null
fi

# 2. data, this tester's branch
if [ -d "$DATA" ] && [ -n "$(ls -A "$DATA" 2>/dev/null)" ]; then
  W="$RUNNER_TEMP/push-data-$JOB"; rm -rf "$W"
  ok=0
  for i in 1 2 3 4 5 6; do
    rm -rf "$W"; git clone -q --depth 1 --branch "$TB" "$URL" "$W" || { sleep 20; continue; }
    cd "$W"; gitid
    mkdir -p "Testing/webkit-data/$RUNF/$JOB"; cp -R "$DATA"/. "Testing/webkit-data/$RUNF/$JOB/"
    git add -A Testing/webkit-data; git commit -q -m "step6 webkit: data of $RUNF $JOB [skip ci]" || true
    if git push -q origin "HEAD:refs/heads/$TB"; then echo "S6W pushed data $TB Testing/webkit-data/$RUNF/$JOB"; ok=1; cd - >/dev/null; break; fi
    cd - >/dev/null; echo "S6W data push failed, try $i"; sleep 20
  done
  [ "$ok" = 1 ] || echo "S6W data push refused"
fi
