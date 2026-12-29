# Altare Xray — Scaleway Serverless Containers

A separate, stateless VLESS + WebSocket image intended for Scaleway Serverless Containers.

The original VLESS + REALITY deployment in the repository root is unchanged.

## Connection design

- Client protocol: VLESS
- Transport: WebSocket
- TLS: terminated by the Scaleway HTTPS endpoint
- Container-side Xray transport security: none
- Container listener: the `PORT` environment variable supplied by Scaleway (default: `8080`)
- WebSocket path: `/xray` by default

Do not enable TLS inside Xray for this deployment. Scaleway terminates HTTPS and forwards the WebSocket request to the container.

## Container image

After the GitHub Actions workflow completes, the image is published as:

```text
ghcr.io/mohammadr3z/altare-xray:scaleway-ws
```

If Scaleway cannot pull the GitHub Container Registry package, make the package public or copy the image to Scaleway Container Registry.

## Deploy on Scaleway

Create a Serverless Container using the image above.

Suggested initial settings:

| Setting | Value |
|---|---|
| Container port | `8080` |
| Request protocol | HTTP/1.1 |
| Min scale | `1` for always-on testing |
| Max scale | `1` initially |
| CPU / memory | Start with the smallest allowed values, then monitor metrics |
| HTTPS | Enabled |
| Custom domain | Optional; use the generated endpoint first |

Set these environment variables:

| Variable | Required | Example |
|---|---|---|
| `XRAY_UUID` | Yes | A UUID generated with `xray uuid` |
| `WS_PATH` | No | `/xray` |
| `XRAY_LOG_LEVEL` | No | `warning` |

The `PORT` variable is reserved and injected by Scaleway. Do not set it manually unless the console explicitly requires a container port value.

Generate a UUID locally with:

```bash
docker run --rm ghcr.io/xtls/xray-core:latest xray uuid
```

Store the UUID as a protected environment variable/secret in Scaleway. The UUID must remain unchanged across restarts and deployments.

## Client settings

Use the HTTPS domain assigned to the Scaleway container (or its configured custom domain):

| Client field | Value |
|---|---|
| Protocol | `VLESS` |
| Address | Scaleway container HTTPS domain |
| Port | `443` |
| UUID | Same value as `XRAY_UUID` |
| Encryption | `none` |
| Network | `ws` |
| TLS | Enabled |
| SNI | Same domain as Address |
| Host | Same domain as Address |
| Path | Same value as `WS_PATH` (default `/xray`) |
| ALPN | `http/1.1` |

## Important Scaleway constraints

- Serverless Containers support HTTP/1.1, HTTP/2, WebSockets, and gRPC. This image uses WebSocket over HTTP/1.1.
- The service is stateless. The Xray config is generated in `/tmp` at startup; no persistent local files are required.
- The container has one exposed ingress port. Scaleway terminates HTTPS; Xray listens on the internal HTTP port.
- Serverless Containers do not provide a predictable dedicated public IP.
- Very small CPU/RAM allocations can cause slowdowns or out-of-memory restarts. Monitor actual resource usage before relying on minimum settings.
- Scaleway documents a maximum request timeout of up to one hour. Long-lived WebSocket tunnels may therefore be disconnected and need to reconnect. Test this behavior before treating the service as a permanent VPN endpoint.
- Free-tier CPU and memory allowances are shared monthly quotas. At 70 mCPU and 128 MB, 33 days of continuous runtime uses approximately 199,584 vCPU-seconds and 356,400 GB-seconds, leaving almost no CPU headroom. Startup, restarts, or additional instances can exceed the free CPU allowance.

This image is an experimental compatibility target, not a guarantee of uninterrupted VPN sessions or zero billing.
