#!/bin/bash
# Step 6 firstrun: pushes one device's pictures of this run to the orphan branch step6/shots-firstrun, under
# <RUNF>/<DEV>/<rep>/: the test's labelled shots (PNG scaled to 600 px JPEG with sips) and the frames cut from the video;
# the test's own half-second bursts only for a repetition whose video gave no frames. One index.tsv per device folder.
# Usage: publish.sh RUNF DEV CAP. Uses the job's own GITHUB_TOKEN only.
set -u
RUNF="$1"; DEV="$2"; CAP="${3:-230}"
BR="step6/shots-firstrun"
WORK="$RUNNER_TEMP/shots-push-$DEV"; rm -rf "$WORK"; mkdir -p "$WORK/$RUNF/$DEV"
IDX="$WORK/$RUNF/$DEV/index.tsv"
n=0
add() { # src dest-dir test label
  local f="$1" d="$2"; mkdir -p "$d"
  local b; b="$(basename "$f")"; b="${b%.*}"
  if [ "${f##*.}" = png ]; then sips -s format jpeg -s formatOptions 70 --resampleWidth 600 "$f" --out "$d/$b.jpg" > /dev/null 2>&1 || return
  else cp "$f" "$d/$b.jpg"; fi
  n=$((n+1))
  printf '%s\t%s\t%s\t%s\t%s\n' "${d#$WORK/$RUNF/$DEV/}/$b.jpg" "$3" "$4" "$DEV" "default" >> "$IDX"
}
for R in "$RESULTS/$DEV"/*/; do
  rep="$(basename "$R")"
  while IFS= read -r -d '' f; do
    [ "$n" -ge "$CAP" ] && break
    b="$(basename "$f" .png)"; IFS='|' read -r s t l <<< "$(echo "$b" | sed 's/__/|/g')"
    add "$f" "$WORK/$RUNF/$DEV/$rep" "$t" "$l"
  done < <(find "$R/shots" -maxdepth 1 -name '*.png' -print0 2> /dev/null | sort -z)
  nf=$(ls "$R/frames" 2> /dev/null | wc -l | tr -d ' ')
  if [ "$nf" -gt 0 ]; then
    while IFS= read -r -d '' f; do
      [ "$n" -ge "$CAP" ] && break
      b="$(basename "$f" .jpg)"; IFS='|' read -r s t l <<< "$(echo "$b" | sed 's/__/|/g')"
      add "$f" "$WORK/$RUNF/$DEV/$rep/frames" "video:$t" "$l"
    done < <(find "$R/frames" -name '*.jpg' -print0 | sort -z)
  else
    while IFS= read -r -d '' f; do
      [ "$n" -ge "$CAP" ] && break
      b="$(basename "$f" .png)"; IFS='|' read -r s t l <<< "$(echo "$b" | sed 's/__/|/g')"
      add "$f" "$WORK/$RUNF/$DEV/$rep/burst" "burst:$t" "$l"
    done < <(find "$R/shots/burst" -name '*.png' -print0 2> /dev/null | sort -z)
  fi
  cp "$R/shots/marks.tsv" "$WORK/$RUNF/$DEV/$rep/marks.tsv" 2> /dev/null || true
done
du -sh "$WORK/$RUNF/$DEV" | sed 's/^/S6SHOTS size /'
echo "S6SHOTS count $n (cap $CAP)"
[ "$n" -eq 0 ] && { echo "S6SHOTS nothing to push"; exit 0; }
cd "$WORK"
git init -q; git config user.name "github-actions[bot]"; git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git remote add origin "https://x-access-token:${GITHUB_TOKEN}@github.com/${GITHUB_REPOSITORY}.git"
for i in 1 2 3 4 5 6; do
  if git fetch -q --depth 1 origin "refs/heads/$BR" 2> /dev/null; then git reset -q FETCH_HEAD; fi
  git add -A "$RUNF/$DEV"; git commit -q -m "Shots $RUNF $DEV" || true
  if git push -q origin "HEAD:refs/heads/$BR"; then echo "S6SHOTS pushed $BR $RUNF/$DEV"; exit 0; fi
  echo "S6SHOTS push failed, try $i"; sleep $((10 + i * 7))
done
echo "S6SHOTS push refused"; exit 1
