#!/bin/bash
# cold.sh SIM APP NAME PAGE TIMES SECONDS POINTS_HIGH [more launch arguments]
# Each time: the app is removed with all it stored, installed, opened at the page, filmed and photographed at the end.
exec 2> /dev/null
SIM="$1"; APP="$2"; NAME="$3"; PAGE="$4"; N="$5"; SECS="$6"; HIGH="$7"; shift 7
OUT="$PWD/vs-out"; ID=org.artificial-minds.app
for i in $(seq 1 "$N"); do
  xcrun simctl terminate "$SIM" $ID > /dev/null 2>&1; xcrun simctl uninstall "$SIM" $ID > /dev/null 2>&1
  xcrun simctl install "$SIM" "$APP" > /dev/null 2>&1 || echo "VS|$NAME-$i|INSTALL FAILED"
  . .github/vs/rec.sh start "$SIM"
  xcrun simctl launch "$SIM" $ID -uiTesting -uiTestingTrace -uiTestingOffline -latestLastVisit "" -introDismissed YES -textStep 1 \
    -uiTestingLateAddress "https://artificial-minds.org/$PAGE" "$@" > /dev/null 2>&1 || echo "VS|$NAME-$i|LAUNCH FAILED"
  sleep "$SECS"
  xcrun simctl io "$SIM" screenshot ".vs/end.png" > /dev/null 2>&1
  . .github/vs/rec.sh stop
  .vs/film .vs/clip.mp4 "$NAME-$i" "$HIGH" "$REC_T0" 0 0 "$OUT" | python3 -u .vs/scrub.py
  [ "$i" -gt 2 ] || cp .vs/clip.mp4 "$OUT/$NAME-$i.mp4"
  python3 -I .github/vs/ink.py .vs/end.png "$NAME-$i" || true
  sips -Z 700 -s format jpeg -s formatOptions 50 .vs/end.png --out "$OUT/$NAME-$i-end.jpg" > /dev/null 2>&1
  T="$(xcrun simctl get_app_container "$SIM" $ID data)/Library/Caches/am-trace.txt"
  echo "VS|$NAME-$i|trace: blank seen $(grep -c 'nudge: the page is blank' "$T") times, painted $(grep -c ' painted' "$T"), cover lifted $(grep -c 'cover lifted' "$T"); $(python3 -I .github/vs/trace.py "$T" "$REC_T0")" | python3 -u .vs/scrub.py
done
