#!/usr/bin/env bash
# NOLAP live class server (LiveKit) for an EXISTING Ubuntu 22.04/24.04 server: the same as cloud-init.yaml.
# Run as root:  sudo bash setup.sh
# Needs: a public IPv4; DNS A records live.nolaptech.com and turn.nolaptech.com -> this server;
# nothing else using ports 80/443; open TCP 80, 443, 7881 and UDP 3478, 50000-60000.
set -e
command -v docker >/dev/null || { apt-get update && apt-get install -y docker.io docker-compose-v2; }
mkdir -p /opt/livekit
[ -f /opt/livekit/docker-compose.yml ] || cat > /opt/livekit/docker-compose.yml <<'EOF'
services:
  caddy:
    image: livekit/caddyl4:v2.11.3
    command: run --config /etc/caddy.yaml --adapter yaml
    restart: unless-stopped
    network_mode: host
    volumes:
      - ./caddy.yaml:/etc/caddy.yaml:ro
      - ./caddy_data:/data
  livekit:
    image: livekit/livekit-server:v1.13.11
    command: --config /etc/livekit.yaml
    restart: unless-stopped
    network_mode: host
    volumes:
      - ./livekit.yaml:/etc/livekit.yaml:ro
EOF
[ -f /opt/livekit/caddy.yaml ] || cat > /opt/livekit/caddy.yaml <<'EOF'
logging:
  logs:
    default:
      level: INFO
storage:
  module: file_system
  root: /data
apps:
  tls:
    certificates:
      automate:
        - live.nolaptech.com
        - turn.nolaptech.com
  layer4:
    servers:
      main:
        listen: [":443"]
        routes:
          - match:
              - tls:
                  sni: [turn.nolaptech.com]
            handle:
              - handler: tls
              - handler: proxy
                proxy_protocol: v2
                upstreams:
                  - dial: ["127.0.0.1:5349"]
          - match:
              - tls:
                  sni: [live.nolaptech.com]
            handle:
              - handler: tls
                connection_policies:
                  - alpn: ["http/1.1"]
              - handler: proxy
                upstreams:
                  - dial: ["127.0.0.1:7880"]
EOF
[ -f /opt/livekit/livekit.yaml ] || cat > /opt/livekit/livekit.yaml <<'EOF'
port: 7880
bind_addresses: [""]
log_level: info
rtc:
  tcp_port: 7881
  port_range_start: 50000
  port_range_end: 60000
  use_external_ip: true
  enable_loopback_candidate: false
turn:
  enabled: true
  domain: turn.nolaptech.com
  tls_port: 5349
  udp_port: 3478
  external_tls: true
  proxy_protocol: true
keys:
  __KEY__: __SECRET__
webhook:
  api_key: __KEY__
  urls:
    - https://classroom.nolaptech.com/classes/live/webhook/
EOF
chmod 0600 /opt/livekit/livekit.yaml
cd /opt/livekit
if grep -q __KEY__ livekit.yaml; then
  KEY="API$(openssl rand -hex 6)"
  SECRET="$(openssl rand -base64 48 | tr -d '/+=\n' | cut -c1-48)"
  sed -i "s|__KEY__|$KEY|g; s|__SECRET__|$SECRET|" livekit.yaml
  printf 'LIVEKIT_URL=wss://live.nolaptech.com\nLIVEKIT_API_KEY=%s\nLIVEKIT_API_SECRET=%s\n' "$KEY" "$SECRET" > /root/railway-settings.txt
  chmod 600 /root/railway-settings.txt
fi
mkdir -p caddy_data
systemctl enable --now docker
docker compose up -d
echo "Done. Your Railway settings are in /root/railway-settings.txt"
