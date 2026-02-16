#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAM1="${CAM1:-$SCRIPT_DIR/images/cam1.jpg}"
CAM2="${CAM2:-$SCRIPT_DIR/images/cam2.jpg}"
AUDIO1="${AUDIO1:-$SCRIPT_DIR/images/whitenoise1.mp3}"
AUDIO2="${AUDIO2:-$SCRIPT_DIR/images/whitenoise2.mp3}"
RTSP_PORT="${RTSP_PORT:-7777}"
PUBLISH_USER="publisher"
PUBLISH_PASS="publisher"

# ---------------------------------------------------------------------------
# Preflight
# ---------------------------------------------------------------------------
for f in "$CAM1" "$CAM2" "$AUDIO1" "$AUDIO2"; do
  [[ -f "$f" ]] || { echo "ERROR: file not found: $f"; exit 1; }
done

if ! command -v mediamtx &>/dev/null; then
  echo "mediamtx not found. Install with:  brew install mediamtx"
  exit 1
fi
if ! command -v ffmpeg &>/dev/null; then
  echo "ffmpeg not found. Install with:  brew install ffmpeg"
  exit 1
fi

# ---------------------------------------------------------------------------
# Cleanup on exit
# ---------------------------------------------------------------------------
PIDS=()
cleanup() {
  echo ""
  echo "Shutting down..."
  for pid in "${PIDS[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
  wait 2>/dev/null
  echo "Done."
}
trap cleanup EXIT INT TERM

# ---------------------------------------------------------------------------
# Start mediamtx
# ---------------------------------------------------------------------------
echo "Starting mediamtx on rtsp://localhost:$RTSP_PORT ..."
mediamtx "$SCRIPT_DIR/mediamtx.yml" &
PIDS+=($!)
sleep 2  # let it bind

# ---------------------------------------------------------------------------
# Helper: launch an ffmpeg publisher
#   $1 = stream name (cam1, cam2)
#   $2 = image path
#   $3 = video codec (libx264 or libx265)
#   $4 = audio file path
# ---------------------------------------------------------------------------
start_stream() {
  local name="$1" img="$2" vcodec="$3" audio="$4"
  local url="rtsp://${PUBLISH_USER}:${PUBLISH_PASS}@localhost:${RTSP_PORT}/${name}"

  echo "Publishing $name ($vcodec + aac) → $url"

  local tune_flag=""
  [[ "$vcodec" == "libx264" ]] && tune_flag="-tune stillimage"

  # shellcheck disable=SC2086
  ffmpeg -loglevel warning \
    -re \
    -loop 1 -framerate 15 -i "$img" \
    -stream_loop -1 -i "$audio" \
    -af "volume=0.05" \
    -c:v "$vcodec" \
      -preset ultrafast \
      $tune_flag \
      -pix_fmt yuv420p \
      -g 30 \
      -b:v 500k \
    -c:a aac \
      -b:a 64k \
      -ar 44100 \
      -ac 1 \
    -f rtsp \
      -rtsp_transport tcp \
      "$url" &
  PIDS+=($!)
}

# ---------------------------------------------------------------------------
# Launch streams
# ---------------------------------------------------------------------------
start_stream "cam1" "$CAM1" libx264 "$AUDIO1"    # H.264
start_stream "cam2" "$CAM2" libx265 "$AUDIO2"    # H.265

# ---------------------------------------------------------------------------
# Print connection info
# ---------------------------------------------------------------------------
echo ""
echo "============================================="
echo " RTSP Test Streams Running"
echo "============================================="
echo ""
echo " cam1 (H.264):  rtsp://admin:baby123@localhost:${RTSP_PORT}/cam1"
echo " cam2 (H.265):  rtsp://admin:baby123@localhost:${RTSP_PORT}/cam2"
echo ""
echo " Auth users:    admin / baby123"
echo "                viewer / view"
echo ""
echo " Test with:     ffplay rtsp://admin:baby123@localhost:${RTSP_PORT}/cam1"
echo ""
echo " Press Ctrl+C to stop."
echo "============================================="
echo ""

# Wait for any child to exit (or Ctrl+C)
wait
