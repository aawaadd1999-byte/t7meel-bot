FROM python:3.11-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
      ffmpeg ca-certificates curl tini \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY requirements.txt /app/
RUN pip install --no-cache-dir -r /app/requirements.txt
COPY bot.py start.sh /app/

ENV PORT=7860 \
    WORK_DIR=/tmp/t7meel \
    POT_URL="" \
    MAX_CONCURRENT=1 \
    SELFTEST_URLS=https://www.youtube.com/watch?v=dQw4w9WgXcQ,https://soundcloud.com/forss/flickermood

EXPOSE 7860
ENTRYPOINT ["/usr/bin/tini","--"]
CMD ["/bin/sh","/app/start.sh"]
