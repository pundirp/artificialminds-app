# Sourced: rec.sh start SIM | rec.sh stop. Sets REC_PID and REC_T0 (the moment the film began, to about 0.1 s).
if [ "$1" = start ]; then
  rm -f .vs/clip.mp4 .vs/rec.log; : > .vs/rec.log
  xcrun simctl io "$2" recordVideo --codec=h264 --force .vs/clip.mp4 > .vs/rec.log 2>&1 &
  REC_PID=$!
  for _ in $(seq 1 100); do grep -qi "recording started" .vs/rec.log && break; sleep 0.05; done
  REC_T0="$(python3 -c 'import time; print("%.3f" % time.time())')"
else
  kill -INT "$REC_PID" 2> /dev/null; wait "$REC_PID" 2> /dev/null
fi
