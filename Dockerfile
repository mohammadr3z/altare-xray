
FROM ghcr.io/xtls/xray-core:latest AS xray

FROM alpine:3.22

RUN apk add --no-cache ca-certificates openssl

COPY --from=xray /usr/local/bin/xray /usr/local/bin/xray

COPY entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh

ENV SERVER_PORT=8443

EXPOSE 8443

ENTRYPOINT ["/entrypoint.sh"]
