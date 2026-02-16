# rtspdummy

A quick-and-dirty fake RTSP camera server for testing RTSP client apps. Streams static images as H.264 and H.265 video with looped audio over RTSP, with Basic/Digest authentication.

Uses [mediamtx](https://github.com/bluenviron/mediamtx) as the RTSP server and ffmpeg to encode and publish streams.

## Streams

| Stream | Video Codec | URL |
|--------|------------|-----|
| cam1 | H.264 | `rtsp://admin:baby123@<host>:7777/cam1` |
| cam2 | H.265 | `rtsp://admin:baby123@<host>:7777/cam2` |

### Auth users

| Username | Password | Access |
|----------|----------|--------|
| `admin` | `baby123` | read |
| `viewer` | `view` | read |

Unauthenticated requests return `401 Unauthorized`.

## Run locally

### Prerequisites

```bash
brew install mediamtx ffmpeg
```

### Start

```bash
./run.sh
```

Ctrl+C to stop. Override defaults with env vars:

```bash
CAM1=/path/to/image.jpg CAM2=/path/to/other.jpg RTSP_PORT=9999 ./run.sh
```

### Test

```bash
ffplay rtsp://admin:baby123@localhost:7777/cam1
```

## Run with Docker

### Build and run

```bash
docker compose up --build
```

Or manually:

```bash
docker build -t rtspdummy .
docker run -d --name rtspdummy \
  -p 7777:7777 \
  -p 7778:7778/udp \
  -p 7779:7779/udp \
  --restart unless-stopped \
  rtspdummy:latest
```

### Deploy to a remote server

```bash
./deploy.sh
```

This builds for `linux/amd64`, saves the image as a tar, SCPs it to the remote host, and loads it. Configure with env vars:

```bash
REMOTE_HOST=10.0.0.5 REMOTE_USER=root ./deploy.sh
```

## QR code generator

Generate QR codes for apps that support scanning camera config (e.g. BabyCam/LocalNanny):

```bash
# Both cameras (default names: Sally & James)
python3 generate_qr.py 192.168.1.100

# Custom names and port
python3 generate_qr.py 192.168.1.100 --port 9999 --cam1-name "Nursery" --cam2-name "Bedroom"

# Single camera from a full RTSP URL
python3 generate_qr.py --url "rtsp://admin:baby123@192.168.1.100:7777/cam1" --name "Nursery"

# Output to a specific directory
python3 generate_qr.py 192.168.1.100 -o /tmp/qrcodes
```

Requires `pip install qrcode[pil]`. Also available inside the Docker image:

```bash
docker run --rm -v $(pwd):/out rtspdummy:latest \
  python3 /usr/local/bin/generate_qr.py 192.168.1.100 -o /out
```

## Customizing media

Replace files in `images/` with your own:

- `cam1.jpg` / `cam2.jpg` — static images shown as video
- `whitenoise1.mp3` / `whitenoise2.mp3` — audio loops (one per camera)

## Configuration

Edit `mediamtx.yml` to change auth users, ports, or add more streams. Edit `run.sh` or `docker-entrypoint.sh` to change ffmpeg encoding settings (bitrate, framerate, volume, etc.).

### Ports

| Port | Protocol | Purpose |
|------|----------|---------|
| 7777 | TCP | RTSP |
| 7778 | UDP | RTP |
| 7779 | UDP | RTCP |
