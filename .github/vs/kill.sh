#!/bin/bash
# kill.sh SIM APP NAME PAGE HIGH: the page is open and drawn; then WebKit's page processes of this job's own simulator end,
# as iOS ends them in the background. Does the page come back drawn?
exec 2> /dev/null
SIM="$1"; APP="$2"; NAME="$3"; PAGE="$4"; HIGH="$5"; OUT="$PWD/vs-out"; ID=org.artificial-minds.app
xcrun simctl terminate "$SIM" $ID > /dev/null 2>&1; xcrun simctl uninstall "$SIM" $ID > /dev/null 2>&1; xcrun simctl install "$SIM" "$APP" > /dev/null 2>&1
xcrun simctl launch "$SIM" $ID -uiTesting -uiTestingTrace -uiTestingOffline -latestLastVisit "" -introDismissed YES -textStep 1 -uiTestingLateAddress "https://artificial-minds.org/$PAGE" > /dev/null 2>&1
sleep 14
. .github/vs/rec.sh start "$SIM"
# Only children of this job's own simulator (its launchd_sim is found by the simulator's id).
LS="$(pgrep -f "launchd_sim.*$SIM" | head -1)"
PIDS="$([ -n "$LS" ] && pgrep -P "$LS" -f WebKit.WebContent)"
echo "VS|$NAME|own simulator's root found: ${LS:+yes}"
for p in $PIDS; do kill -9 "$p"; done
echo "VS|$NAME|page processes ended: $(echo $PIDS | wc -w | tr -d ' ')"
sleep 8
xcrun simctl io "$SIM" screenshot ".vs/end.png" > /dev/null 2>&1
. .github/vs/rec.sh stop
.vs/film .vs/clip.mp4 "$NAME" "$HIGH" "$REC_T0" 0 0 "$OUT" | python3 -u .vs/scrub.py
cp .vs/clip.mp4 "$OUT/$NAME.mp4"
python3 -I .github/vs/ink.py .vs/end.png "$NAME"
sips -Z 700 -s format jpeg -s formatOptions 50 .vs/end.png --out "$OUT/$NAME-end.jpg" > /dev/null 2>&1
T="$(xcrun simctl get_app_container "$SIM" $ID data)/Library/Caches/am-trace.txt"
echo "VS|$NAME|trace: $(python3 -I .github/vs/trace.py "$T" "$REC_T0")" | python3 -u .vs/scrub.py
