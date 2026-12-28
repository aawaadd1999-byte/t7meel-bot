# stage 1: YouTube PO-token provider (bgutil) - helps datacenter IPs get a player response
FROM node:22-slim AS pot
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates \
 && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 https://github.com/Brainicism/bgutil-ytdlp-pot-provider.git /opt/bgutil \
 && cd /opt/bgutil/server && npm install --no-audit --no-fund && npx tsc

FROM python:3.11-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
      ffmpeg ca-certificates curl tini \
 && rm -rf /var/lib/apt/lists/*
COPY --from=pot /usr/local/bin/node /usr/local/bin/node
COPY --from=pot /opt/bgutil /opt/bgutil

WORKDIR /app
COPY requirements.txt /app/
RUN pip install --no-cache-dir -r /app/requirements.txt
COPY bot.py start.sh /app/

ENV PORT=7860 \
    WORK_DIR=/tmp/t7meel \
    POT_URL=http://127.0.0.1:4416 \
    MAX_CONCURRENT=1 \
    YT_MATRIX=0 \
    SELFTEST_URLS=https://www.youtube.com/watch?v=jNQXAC9IVRw,https://soundcloud.com/forss/flickermood

EXPOSE 7860
ENTRYPOINT ["/usr/bin/tini","--"]
CMD ["/bin/sh","/app/start.sh"]
