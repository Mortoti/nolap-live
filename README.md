# NOLAP Live server

## Server needs

- Ubuntu 22.04 or 24.04, 4 vCPU, 8 GB RAM, public IPv4
- Ports 80 and 443 free
- Open from the internet: TCP 80, 443, 7881 and UDP 3478, 50000–60000

## Steps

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

## If something is wrong

```bash
cd /opt/livekit && sudo docker compose logs --tail 50
```

Send me the output. To restart: `cd /opt/livekit && sudo docker compose restart`
