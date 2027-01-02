#!/bin/bash
exec 2> /dev/null
# One round of the walk: takes the steps for round N (from this commit, or from branch duet/steps, folder <run id>),
# hands each device its list, waits for their pictures and puts them in out/round-N. Prints no path.
N="$1"; W="$PWD/.duet"; OUT="$PWD/duet-out/round-$N"
mkdir -p "$OUT"
[ -f "$W/over" ] && { echo "DUET round $N: the walk is over"; exit 0; }
LEFT=$(( JOB_T0 + BUDGET * 60 - $(date +%s) ))
[ "$LEFT" -lt 90 ] && { echo "DUET round $N: no time left"; touch "$W/over"; for k in $(cut -d' ' -f1 "$W/sims.txt"); do touch "$W/$k/in/end"; done; exit 0; }
F=".github/duet/rounds/$N.json"
if [ ! -f "$F" ]; then
  F="$W/steps.json"; rm -f "$F"
  [ -d "$W/steps" ] || git init -q "$W/steps" > /dev/null 2>&1
  T=$(( $(date +%s) + DUET_WAIT ))
  while [ "$(date +%s)" -lt "$T" ]; do
    ( cd "$W/steps" && git fetch -q --depth 1 https://github.com/pundirp/artificialminds-app.git duet/steps && git show "FETCH_HEAD:$GITHUB_RUN_ID/$N.json" ) > "$F.part" 2> /dev/null && { mv "$F.part" "$F"; break; }
    sleep 6
  done
fi
if [ ! -s "$F" ] || grep -qE '^"end": *\[' "$F"; then
  echo "DUET round $N: no more steps"; touch "$W/over"
  for k in $(cut -d' ' -f1 "$W/sims.txt"); do touch "$W/$k/in/end"; done
  exit 0
fi
T0=$(date +%s)
if [ "$N" -gt 1 ]; then
  P=49373
  while read -r key id; do
    Z="$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1])).get("boot",{}).get(sys.argv[2],""))' "$F" "$key")"
    [ -n "$Z" ] && { bash .github/duet/walker.sh "$key" "$id" "$P" "$N" "$Z" & }
    P=$((P + 1))
  done < "$W/sims.txt"
  wait
fi
KEYS="$(python3 -I - "$F" "$W" "$N" <<'PY'
import json, os, sys
f, w, n = sys.argv[1:4]
d = json.load(open(f)); keys = [l.split()[0] for l in open(w + "/sims.txt") if l.strip()]
for k in keys:
    steps = d.get(k, d.get("all", []))
    tmp = f"{w}/{k}/in/{n}.tmp"
    json.dump(steps, open(tmp, "w")); os.replace(tmp, f"{w}/{k}/in/{n}.json")
print(" ".join(keys))
PY
)"
LEFT=$(( JOB_T0 + BUDGET * 60 - $(date +%s) ))
END=$(( $(date +%s) + LEFT ))
for k in $KEYS; do
  while [ ! -f "$W/$k/out/$N/DONE" ] && [ "$(date +%s)" -lt "$END" ]; do
    if ! kill -0 "$(cat "$W/$k/pid")" 2> /dev/null; then echo "DUET $k: the walker stopped"; break; fi
    sleep 1
  done
  mkdir -p "$OUT/$k"
  cp "$W/$k/out/$N/"* "$OUT/$k/" 2> /dev/null
  for f in "$W/$k/private/"*.mp4; do   # measured here, then deleted: no picture of that page leaves the job
    [ -f "$f" ] || continue
    b="$(basename "$f" .mp4)"; "$W/shift" "$f" "$OUT/$k/${b#private-}-moves" | sed "s/^/$k ${b#private-}: /"; rm -f "$f"
  done
  run=0; for f in "$OUT/$k/"fl-*.mp4; do [ -f "$f" ] && { b="$(basename "$f" .mp4)"; ( for t in 1 2 3; do "$W/frames" "$f" "$OUT/$k/s-$b" "${LONG:-1600}" 2>&1 | tail -2 | cut -c1-200 | sed "s/^/$k $b: /"; [ -s "$OUT/$k/s-$b.csv" ] && break; echo "$k $b: try $t gave no film, free $(df -h . | tail -1 | awk '{print $4}'), source $(stat -f %z "$f") bytes"; rm -f "$OUT/$k/s-$b.mp4"; sleep 3; done; [ -s "$OUT/$k/s-$b.csv" ] && rm -f "$f" ) & run=$((run + 1)); [ $((run % 4)) = 0 ] && wait; }; done; wait
  for f in "$OUT/$k/"op-*.mp4; do [ -f "$f" ] && { b="$(basename "$f" .mp4)"; "$W/frames" "$f" "$OUT/$k/s-$b" | sed "s/^/$k $b: /"; rm -f "$f"; }; done
  for f in "$OUT/$k/"still-*.mp4; do [ -f "$f" ] && { b="$(basename "$f" .mp4)"; "$W/shift" "$f" "$OUT/$k/$b-moves" | sed "s/^/$k $b: /"; }; done
  [ -f "$OUT/$k/log.txt" ] && { python3 -I .github/duet/scrub.py "$OUT/$k/log.txt" > "$W/tmp.txt"; mv "$W/tmp.txt" "$OUT/$k/log.txt"; }
  # The files of a round can be downloaded from the run: no person's name leaves the Mac in them.
  rm -f "$OUT/$k/"*about*.jpg "$OUT/$k/"*about*.txt   # the introduction of Still Point names a person: it is looked at by its steps in the log alone
  for f in "$OUT/$k/"*.txt; do [ -f "$f" ] && sed -E -i '' -e 's/, by [A-Z][a-z]+( [A-Z][a-z]+)?(: 70 Books)/\2/g' -e 's/Pundir/(name)/g' "$f"; done
  echo "DUET round $N $k: $(ls "$OUT/$k" | grep -c jpg) pictures, $([ -f "$W/$k/out/$N/DONE" ] && echo complete || echo NOT complete)"
done
cat "$W"/*/mirror.log 2> /dev/null | grep -oE '"(GET|HEAD) [^"]*" [0-9]+' | sort | uniq -c > "$OUT/mirror-requests.txt"
# Everything that was seen goes out sealed, in pieces of 40 MB, and is looked at before any of it is shown.
S="$PWD/duet-out/seal-$N"; mkdir -p "$S"
tar -C "$PWD/duet-out" -czf "$W/round.tgz" "round-$N" && openssl smime -encrypt -aes256 -binary -outform DER -in "$W/round.tgz" -out "$W/round.sealed" .github/duet/lists.pem && split -b 40m "$W/round.sealed" "$S/sealed-"
echo "DUET sealed: $(ls "$S" | wc -l | tr -d ' ') pieces, $(stat -f %z "$W/round.sealed") bytes"; rm -rf "$W/round.tgz" "$W/round.sealed" "$OUT"
echo "DUET free $(df -h . | tail -1 | awk '{print $4}')"; echo "DUET round $N took $(( $(date +%s) - T0 )) s"
exit 0
