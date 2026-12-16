#!/bin/bash
# Step 6: scale the PNG screenshots under SRC to JPEG (600 px wide at most) and push them to the orphan branch
# step6/shots-<tester>, in the folder <run>/<device>, with an index.tsv. Uses the job's own GITHUB_TOKEN only.
# Usage: publish-shots.sh TESTER SRC_DIR RUN_FOLDER DEVICE TEXTSIZE
# File names are expected as <seq>__<test>__<label>.png; anything else is indexed with the test column empty.
set -u
TESTER="$1"; SRC="$2"; RUNF="$3"; DEV="$4"; SIZE="${5:-default}"
BR="step6/shots-$TESTER"
WORK="$RUNNER_TEMP/shots-push-$TESTER"
OUT="$WORK/$RUNF/$DEV"
rm -rf "$WORK"; mkdir -p "$OUT"
CAP="${S6_CAP:-400}"; n=0; bytes=0
while IFS= read -r -d '' f; do
  n=$((n+1)); [ "$n" -gt "$CAP" ] && { echo "S6SHOTS cap reached at $CAP"; break; }
  b="$(basename "$f" .png)"
  sips -s format jpeg -s formatOptions 70 --resampleWidth 600 "$f" --out "$OUT/$b.jpg" >/dev/null 2>&1 || cp "$f" "$OUT/$b.png"
  IFS='|' read -r seq test label <<<"$(echo "$b" | sed 's/__/|/g')"
  printf '%s\t%s\t%s\t%s\t%s\n' "$b.jpg" "${test:-}" "${label:-$b}" "$DEV" "$SIZE" >> "$OUT/index.tsv"
done < <(find "$SRC" -name '*.png' -print0 | sort -z)
for t in "$SRC"/*.txt; do [ -f "$t" ] && cp "$t" "$OUT/"; done
du -sh "$OUT" | sed 's/^/S6SHOTS size /'
echo "S6SHOTS count $n"
[ "$n" -eq 0 ] && ! ls "$OUT"/*.txt >/dev/null 2>&1 && { echo "S6SHOTS nothing to push"; exit 0; }
cd "$WORK"
git init -q; git config user.name "github-actions[bot]"; git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git remote add origin "https://x-access-token:${GITHUB_TOKEN}@github.com/${GITHUB_REPOSITORY}.git"
for i in 1 2 3 4 5; do
  if git fetch -q --depth 1 origin "refs/heads/$BR" 2>/dev/null; then
    git reset -q FETCH_HEAD
  fi
  git add -A "$RUNF"; git commit -q -m "Shots $RUNF $DEV" || true
  if git push -q origin "HEAD:refs/heads/$BR"; then echo "S6SHOTS pushed $BR $RUNF/$DEV"; exit 0; fi
  echo "S6SHOTS push failed, try $i"; sleep 20
done
echo "S6SHOTS push refused"; exit 1
