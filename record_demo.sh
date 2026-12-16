#!/usr/bin/env bash
# Record the 3-minute demo with OBS Studio while MATLAB plays the cue sheet.
#   ./record_demo.sh            -> demo_recording.mp4 (exactly 180 s)
#   ./record_demo.sh 20 t.mp4   -> short test
# Uses an OBS scene collection "MatlabDemo" (a copy of "Untitled" with only the
# Screen Capture source shown) and puts your global OBS settings back afterwards.
# Don't touch the computer while it records: OBS captures the whole screen.
set -euo pipefail
cd "$(dirname "$0")"
DUR=${1:-180}
OUT=${2:-demo_recording.mp4}
OBSCFG="$HOME/.config/obs-studio"
VIDDIR=$(grep -m1 '^FilePath=' "$OBSCFG/basic/profiles/Untitled/basic.ini" | cut -d= -f2)
WORK=$(mktemp -d)
GO="$WORK/go"

# 1. scene collection with the screen capture visible
python3 - "$OBSCFG/basic/scenes" <<'EOF'
import json, sys, os
d = json.load(open(os.path.join(sys.argv[1], 'Untitled.json')))
d['name'] = 'MatlabDemo'
for s in d['sources']:
    for item in s.get('settings', {}).get('items', []):
        item['visible'] = item['name'] == 'Screen Capture (PipeWire)'
json.dump(d, open(os.path.join(sys.argv[1], 'MatlabDemo.json'), 'w'), indent=4)
EOF
cp "$OBSCFG/global.ini" "$WORK/global.ini.bak"
restore() { cp "$WORK/global.ini.bak" "$OBSCFG/global.ini"; }
trap restore EXIT

# 2. MATLAB opens the model and waits for the go file
matlab -nodesktop -r "record_demo('$GO',$DUR); exit" > "$WORK/matlab.log" 2>&1 &
MPID=$!
echo "Waiting for MATLAB to open the model..."
until [ -f "$GO.ready" ]; do
  sleep 1
  kill -0 $MPID 2>/dev/null || { cat "$WORK/matlab.log"; exit 1; }
done
sleep 3

# 3. OBS starts recording
before=$(ls -t "$VIDDIR" 2>/dev/null | head -1 || true)
obs --collection MatlabDemo --startrecording --minimize-to-tray \
    --disable-shutdown-check --disable-missing-files-check > "$WORK/obs.log" 2>&1 &
OPID=$!
OBSLOG=""
for _ in $(seq 60); do
  sleep 1
  OBSLOG=$(ls -t "$OBSCFG/logs/"*.txt | head -1)
  grep -q "Recording Start" "$OBSLOG" 2>/dev/null && break
done
grep -q "Recording Start" "$OBSLOG" || { echo "OBS did not start recording"; kill $OPID; exit 1; }
sleep 2
GOTIME=$(date +%s.%N)
touch "$GO"
echo "Recording... (${DUR} s)"

# 4. wait for MATLAB to finish, then stop OBS cleanly
wait $MPID || true
sleep 1
kill -INT $OPID
wait $OPID || true

# 5. trim to exactly DUR seconds from the go moment
RAW=$(ls -t "$VIDDIR"/* | head -1)
[ "$(basename "$RAW")" != "$before" ] || { echo "No new OBS recording found"; exit 1; }
RECSTART=$(grep "Recording Start" "$OBSLOG" | tail -1 | cut -d: -f1-3)
OFFSET=$(python3 -c "
import datetime as d, sys
go = d.datetime.fromtimestamp(float('$GOTIME'))
h, m, s = '$RECSTART'.split(':')
rs = go.replace(hour=int(h), minute=int(m), second=0, microsecond=0) + d.timedelta(seconds=float(s))
print(max(0.0, (go - rs).total_seconds()))")
echo "OBS file: $RAW  (cues start at ${OFFSET}s)"
ffmpeg -y -loglevel error -ss "$OFFSET" -i "$RAW" -t "$DUR" \
  -c:v libx264 -crf 18 -preset medium -pix_fmt yuv420p -an "$OUT"
echo "Saved $OUT ($(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT") s)"
