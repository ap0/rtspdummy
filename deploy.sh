#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
IMAGE_NAME="rtspdummy"
IMAGE_TAG="latest"
IMAGE_FILE="/tmp/${IMAGE_NAME}.tar"
REMOTE_HOST="${REMOTE_HOST:-192.168.68.10}"
REMOTE_USER="${REMOTE_USER:-root}"

echo "=== Building ${IMAGE_NAME}:${IMAGE_TAG} for linux/amd64 ==="
docker buildx build \
  --platform linux/amd64 \
  -t "${IMAGE_NAME}:${IMAGE_TAG}" \
  --load \
  "$SCRIPT_DIR"

echo ""
echo "=== Saving image to ${IMAGE_FILE} ==="
docker save "${IMAGE_NAME}:${IMAGE_TAG}" -o "$IMAGE_FILE"
echo "Image size: $(du -h "$IMAGE_FILE" | cut -f1)"

echo ""
echo "=== Copying to ${REMOTE_USER}@${REMOTE_HOST} ==="
scp "$IMAGE_FILE" "${REMOTE_USER}@${REMOTE_HOST}:/tmp/${IMAGE_NAME}.tar"

echo ""
echo "=== Loading image on remote ==="
ssh "${REMOTE_USER}@${REMOTE_HOST}" "docker load -i /tmp/${IMAGE_NAME}.tar && rm /tmp/${IMAGE_NAME}.tar"

echo ""
echo "=== Cleaning up local tar ==="
rm -f "$IMAGE_FILE"

echo ""
echo "============================================="
echo " Deployed ${IMAGE_NAME}:${IMAGE_TAG} to ${REMOTE_HOST}"
echo "============================================="
echo ""
echo " Run on unraid:"
echo "   docker run -d --name rtspdummy -p 7777:7777 -p 7778:7778/udp -p 7779:7779/udp --restart unless-stopped rtspdummy:latest"
echo ""
echo " Generate QR codes (saves to current dir):"
echo "   docker run --rm -v \$(pwd):/out rtspdummy:latest python3 /usr/local/bin/generate_qr.py ${REMOTE_HOST} -o /out"
echo ""
echo " Or stop/remove:"
echo "   docker stop rtspdummy && docker rm rtspdummy"
echo "============================================="
