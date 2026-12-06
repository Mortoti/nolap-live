# NOLAP Live

The self-hosted video server behind live classes on [NOLAP Classroom](https://classroom.nolaptech.com), an online
classroom for schools and universities in Ghana.

NOLAP Classroom runs live classes with [LiveKit](https://github.com/livekit/livekit), an open-source WebRTC media
server. This repo deploys LiveKit on our own server, so classes are not limited by a hosted plan.

> **Setting up the server?** Go straight to [Server setup](#server-setup-for-the-server-admin).

## Why self-host

- **Scale:** the first cohort runs 4 tracks of live classes in parallel, with about 100 students in total. LiveKit
  Cloud's free plan caps a project at 100 people connected at once, across all rooms, and limits minutes per month.
- **Hosting:** the main platform runs on Railway, which can't accept inbound UDP. Real-time video needs UDP, so the
  media server has to run on its own machine.
- **Cost:** one small VPS with plenty of included bandwidth costs much less than paying per participant-minute or per
  GB of egress.
- **Data:** student video stays on infrastructure we control.

## How it works

```mermaid
flowchart LR
    S[Students and lecturers<br/>browser or phone] -- "wss :443" --> C
    S -- "WebRTC media<br/>UDP 50000–60000<br/>or TCP 7881" --> L
    S -- "TURN/TLS :443<br/>(strict Wi-Fi)" --> C
    C[Caddy<br/>TLS + SNI routing] -- "live.nolaptech.com" --> L[LiveKit server]
    C -- "turn.nolaptech.com" --> T[LiveKit TURN]
    W[NOLAP Classroom<br/>Django on Railway] -- "signed join tokens" --> S
    L -- "signed webhooks<br/>(attendance)" --> W
```

- **The classroom (Django)** signs a short-lived join token for each person, with what they're allowed to publish
  (the lecturer: camera, microphone and screen; students: only what the lecturer allows).
- **LiveKit** forwards audio and video between people (an SFU), with simulcast so each viewer gets a quality that fits
  their connection.
- **Caddy** serves HTTPS on port 443 and gets its certificates automatically. It routes by domain name, so the main
  server and the TURN relay share port 443.
- **The TURN relay** lets students on school or office networks that block everything except HTTPS still join.
- **Webhooks** tell the classroom who joined and left, for attendance.

## Design choices

- **No secrets in the repo.** The API key and secret are generated on the server at first boot and never leave it.
  That's why this repo can be public.
- **One script, two ways to set up:** `cloud-init.yaml` for a new cloud server (paste it when creating the server), or
  `setup.sh` for an existing one. Both produce the same setup.
- **Official images, pinned versions:** `livekit/livekit-server` and `livekit/caddyl4`. Nothing is built from source,
  and upgrades are deliberate.
- **Host networking:** LiveKit needs a wide UDP port range, so the containers use the host network instead of port
  mapping.
- **Real client addresses for TURN:** Caddy passes them on with the PROXY protocol, which some browsers need.
- **Easy fallback:** the classroom only needs three settings (URL, key, secret). Switching back to LiveKit Cloud takes
  a minute.

## Server size

4 vCPU, 8 GB RAM and a public IPv4 address handle about 100 people in a class comfortably. Most of them only watch,
which is light work for an SFU. Bandwidth, not CPU, is what grows with class size.

| File | What it is |
|---|---|
| `setup.sh` | Installs everything on an existing Ubuntu server |
| `cloud-init.yaml` | The same, for a new cloud server |

---

## Server setup (for the server admin)

### Server needs

- Ubuntu 22.04 or 24.04, 4 vCPU, 8 GB RAM, public IPv4
- Ports 80 and 443 free
- Open from the internet: TCP 80, 443, 7881 and UDP 3478, 50000–60000

### Steps

1. Send me the server's public IP address. Wait until I tell you the DNS is done.

2. Copy `setup.sh` to the server and run:

   ```bash
   sed -i 's/\r$//' setup.sh && sudo bash setup.sh
   ```

3. Check both `caddy` and `livekit` say "Up":

   ```bash
   cd /opt/livekit && sudo docker compose ps
   ```

4. Open https://live.nolaptech.com in a browser. It should show "OK".

5. Get the keys and send them to me **privately**:

   ```bash
   sudo cat /root/railway-settings.txt
   ```

### If something is wrong

```bash
cd /opt/livekit && sudo docker compose logs --tail 50
```

Send me the output. To restart: `cd /opt/livekit && sudo docker compose restart`

---

Built by [Mortoti](https://github.com/Mortoti) at NOLAP Technologies.
