FROM ghcr.io/xtls/xray-core:latest AS xray

FROM alpine:3.22

RUN apk add --no-cache ca-certificates

COPY --from=xray /usr/local/bin/xray /usr/local/bin/xray
COPY entrypoint.sh /entrypoint.sh

RUN chmod 755 /entrypoint.sh

ENV PORT=8080
ENV WS_PATH=/xray

EXPOSE 8080

ENTRYPOINT ["/entrypoint.sh"]
