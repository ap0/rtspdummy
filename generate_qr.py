#!/usr/bin/env python3
"""Generate BabyCam QR codes for rtspdummy RTSP streams.

Usage:
  generate_qr.py <hostname> [--port PORT] [--output-dir DIR]
  generate_qr.py --url rtsp://admin:baby123@192.168.1.50:8855/cam1 --name "Sally"

Examples:
  # Generate QR codes for both cameras using defaults:
  generate_qr.py 192.168.69.162

  # Custom port:
  generate_qr.py myserver.local --port 9000

  # Single camera from full URL:
  generate_qr.py --url rtsp://admin:baby123@10.0.0.5:8855/cam1 --name Sally
"""

import argparse
import json
import sys
from pathlib import Path

try:
    import qrcode
except ImportError:
    print("Error: qrcode module not found. Install with: pip install qrcode[pil]", file=sys.stderr)
    sys.exit(1)


def make_camera(name, hostname, port, username, password, path):
    return {
        "name": name,
        "hostname": hostname,
        "username": username,
        "password": password,
        "path": path,
        "port": port,
    }


def make_payload(cameras):
    return json.dumps({"cameras": cameras, "appVersion": "1.0"})


def save_qr(data, path):
    img = qrcode.make(data, error_correction=qrcode.constants.ERROR_CORRECT_H)
    img.save(str(path))
    print(f"  {path}")


def parse_rtsp_url(url):
    """Parse rtsp://user:pass@host:port/path"""
    if not url.startswith("rtsp://"):
        raise ValueError("URL must start with rtsp://")
    rest = url[7:]

    username, password = "", ""
    if "@" in rest:
        creds, rest = rest.rsplit("@", 1)
        if ":" in creds:
            username, password = creds.split(":", 1)
        else:
            username = creds

    if "/" in rest:
        hostport, path = rest.split("/", 1)
        path = "/" + path
    else:
        hostport = rest
        path = "/"

    if ":" in hostport:
        hostname, port_str = hostport.rsplit(":", 1)
        port = int(port_str)
    else:
        hostname = hostport
        port = 554

    return hostname, port, username, password, path


def main():
    parser = argparse.ArgumentParser(description="Generate BabyCam QR codes for rtspdummy")
    parser.add_argument("hostname", nargs="?", help="Server hostname or IP")
    parser.add_argument("--port", type=int, default=7777, help="RTSP port (default: 8855)")
    parser.add_argument("--user", default="admin", help="Username (default: admin)")
    parser.add_argument("--password", default="baby123", help="Password (default: baby123)")
    parser.add_argument("--cam1-name", default="Sally", help="Name for cam1 (default: Sally)")
    parser.add_argument("--cam2-name", default="James", help="Name for cam2 (default: James)")
    parser.add_argument("--url", help="Full RTSP URL for a single camera")
    parser.add_argument("--name", help="Camera name (used with --url)")
    parser.add_argument("--output-dir", "-o", default=".", help="Output directory (default: current dir)")
    args = parser.parse_args()

    output_dir = Path(args.output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    if args.url:
        # Single camera mode from URL
        hostname, port, username, password, path = parse_rtsp_url(args.url)
        name = args.name or "Camera"
        cam = make_camera(name, hostname, port, username, password, path)
        print(f"Generating QR code for '{name}':")
        save_qr(make_payload([cam]), output_dir / "qr_camera.png")
    elif args.hostname:
        # Default two-camera mode
        cam1 = make_camera(args.cam1_name, args.hostname, args.port, args.user, args.password, "/cam1")
        cam2 = make_camera(args.cam2_name, args.hostname, args.port, args.user, args.password, "/cam2")
        print("Generating QR codes:")
        save_qr(make_payload([cam1]), output_dir / "qr_cam1.png")
        save_qr(make_payload([cam2]), output_dir / "qr_cam2.png")
        save_qr(make_payload([cam1, cam2]), output_dir / "qr_both.png")
    else:
        parser.print_help()
        sys.exit(1)


if __name__ == "__main__":
    main()
