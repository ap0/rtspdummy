#!/usr/bin/env bash
set -euo pipefail

CAM1="${CAM1:-/images/cam1.jpg}"
CAM2="${CAM2:-/images/cam2.jpg}"
AUDIO1="${AUDIO1:-/images/whitenoise1.mp3}"
AUDIO2="${AUDIO2:-/images/whitenoise2.mp3}"
RTSP_PORT="${RTSP_PORT:-7777}"
PUBLISH_USER="publisher"
PUBLISH_PASS="publisher"

PIDS=()
cleanup() {
  for pid in "${PIDS[@]}"; do kill "$pid" 2>/dev/null || true; done
  wait 2>/dev/null
}
trap cleanup EXIT INT TERM

mediamtx /etc/mediamtx.yml &
PIDS+=($!)
sleep 2

start_stream() {
  local name="$1" img="$2" vcodec="$3" audio="$4"
  local tune_flag=""
  [[ "$vcodec" == "libx264" ]] && tune_flag="-tune stillimage"
  ffmpeg -loglevel warning -re \
    -loop 1 -framerate 15 -i "$img" \
    -stream_loop -1 -i "$audio" \
    -af "volume=0.05" \
    -c:v "$vcodec" -preset ultrafast $tune_flag \
      -pix_fmt yuv420p -g 30 -b:v 500k \
    -c:a aac -b:a 64k -ar 44100 -ac 1 \
    -f rtsp -rtsp_transport tcp \
    "rtsp://${PUBLISH_USER}:${PUBLISH_PASS}@localhost:${RTSP_PORT}/${name}" &
  PIDS+=($!)
}

start_stream "cam1" "$CAM1" libx264 "$AUDIO1"
start_stream "cam2" "$CAM2" libx265 "$AUDIO2"

echo "RTSP streams ready on port $RTSP_PORT"
wait
