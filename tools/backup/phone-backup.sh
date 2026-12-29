#!/bin/bash
# READ-ONLY full backup of the WP60 (everything except userdata) with mtkclient.
# Reads flash only; the loader runs from the phone's RAM. Never add w/e/da commands here.
# Usage: MTKCLIENT=<mtkclient dir> phone-backup.sh <new output dir> <DA_BR.bin> <preloader .bin>
HERE=$(cd "$(dirname "$0")" && pwd)
[ $# = 3 ] || { sed -n 2,4p "$0"; exit 1; }
OUT=$(realpath -m "$1"); DA=$(realpath -m "$2"); PL=$(realpath -m "$3"); LOG=$OUT.log; RUN=$OUT.run
[ -f "$MTKCLIENT/mtk.py" ] || { echo "set MTKCLIENT to the mtkclient folder"; exit 1; }
export MTKCLIENT=$(realpath "$MTKCLIENT")
[ -e "$OUT/gpt.bin" ] && { echo "$OUT already holds a backup, refusing to overwrite"; exit 1; }
[ "$(df --output=avail -BG "$(dirname "$OUT")" | tail -1 | tr -dc 0-9)" -ge 20 ] || { echo "less than 20 GB free"; exit 1; }
[ -s "$DA" ] && [ -s "$PL" ] || { echo "loader missing"; exit 1; }
umask 077; mkdir -p "$OUT" "$RUN"; rm -f "$RUN/.state" "$OUT/.state"; cd "$RUN" || exit 1
export PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1
echo "waiting for the phone to disconnect" | tee "$LOG"
for i in $(seq 900); do lsusb -d 0e8d: >/dev/null || break; sleep 1; done
lsusb -d 0e8d: >/dev/null && { echo "phone never disconnected"; exit 1; }
echo "listening $(date +%T)" | tee -a "$LOG"
timeout 3600 python3 "$HERE/mtk-readonly.py" rl "$OUT" --skip userdata --loader "$DA" --preloader "$PL" >>"$LOG" 2>&1 &
pid=$!
# stall check: once the phone is detected, the log must keep growing
last=0; idle=0
while kill -0 $pid 2>/dev/null; do
  sleep 5
  grep -aq "Device detected" "$LOG" || continue
  now=$(stat -c %s "$LOG"); if [ "$now" = "$last" ]; then idle=$((idle+5)); else idle=0; last=$now; fi
  [ $idle -ge 60 ] && { echo "STALLED, stopping" | tee -a "$LOG"; kill $pid; break; }
done
wait $pid; rc=$?; echo "rl exit=$rc $(date +%T)" | tee -a "$LOG"
# mtkclient can exit 0 without having read anything, so check the files
for f in gpt nvram super flashinfo lu0 lu1; do
  [ -s "$OUT/$f.bin" ] || { echo "INCOMPLETE: $f.bin is missing" | tee -a "$LOG"; exit 1; }
done
[ $rc = 0 ] && echo "done, now run verify-backup.py" | tee -a "$LOG"
exit $rc
