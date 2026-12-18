#!/bin/bash
# Step 7b firstrun: copies one device's pictures of this run into OUT for the run artifact: the test's labelled shots
# (PNG scaled to 600 px JPEG with sips), the frames cut from the video, each repetition's marks.tsv and test log lines.
# Usage: gather.sh DEV OUT. Needs RESULTS in the environment.
set -u
DEV="$1"; OUT="$2"; mkdir -p "$OUT"
n=0
for R in "$RESULTS/$DEV"/*/; do
  [ -d "$R" ] || continue
  rep="$(basename "$R")"; D="$OUT/$rep"; mkdir -p "$D/frames"
  while IFS= read -r -d '' f; do
    b="$(basename "$f" .png)"
    sips -s format jpeg -s formatOptions 70 --resampleWidth 600 "$f" --out "$D/$b.jpg" > /dev/null 2>&1 && n=$((n+1))
  done < <(find "$R/shots" -maxdepth 1 -name '*.png' -print0 2> /dev/null | sort -z)
  cp "$R"/frames/*.jpg "$D/frames/" 2> /dev/null || true
  cp "$R/shots/marks.tsv" "$D/marks.tsv" 2> /dev/null || true
  grep -E "S7B\||S7SHELL\||S7F t=|Test Case .*(passed|failed)|error: " "$R/test.log" > "$D/test-lines.txt" 2> /dev/null || true
  cp "$R/am-trace.txt" "$D/am-trace.txt" 2> /dev/null || true
  cp "$R/cut.log" "$D/cut.log" 2> /dev/null || true
  # Public artifact: no path of the machine in any text file.
  for f in "$D"/*.txt "$D"/*.log; do [ -f "$f" ] && sed -i '' -e "s#${GITHUB_WORKSPACE:-/nonexistent}#WS#g" -e "s#${HOME:-/nonexistent}#HOME#g" "$f"; done
done
du -sh "$OUT" | sed 's/^/S7GATHER size /'
echo "S7GATHER shots $n, frames $(find "$OUT" -path '*frames*' -name '*.jpg' | wc -l | tr -d ' ')"
