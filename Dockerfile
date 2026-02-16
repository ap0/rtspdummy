FROM bluenviron/mediamtx:latest AS mediamtx

FROM jrottenberg/ffmpeg:7-ubuntu AS runtime

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip bash \
    && pip3 install --no-cache-dir --break-system-packages qrcode[pil] \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

COPY --from=mediamtx /mediamtx /usr/local/bin/mediamtx
COPY mediamtx.yml /etc/mediamtx.yml
COPY docker-entrypoint.sh /entrypoint.sh
COPY generate_qr.py /usr/local/bin/generate_qr.py
RUN chmod +x /entrypoint.sh /usr/local/bin/generate_qr.py

COPY images/ /images/

EXPOSE 7777/tcp 7778/udp 7779/udp

ENTRYPOINT []
CMD ["/entrypoint.sh"]
