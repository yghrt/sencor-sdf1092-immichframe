#!/system/bin/sh
# Start tailscaled in userspace mode with a local HTTP proxy on 127.0.0.1:1055.
# Testing only. Run as root:  su -c 'sh /data/local/tmp/ts/ts-start.sh'
D=/data/local/tmp/ts
ps | grep -q "[/]data/local/tmp/ts/tailscaled" && { echo "tailscaled already running"; exit 0; }
setsid nohup $D/tailscaled \
  --tun=userspace-networking \
  --statedir=$D/state \
  --socket=$D/tailscaled.sock \
  --outbound-http-proxy-listen=127.0.0.1:1055 \
  --socks5-server=127.0.0.1:1056 \
  > $D/tailscaled.log 2>&1 < /dev/null &
echo "tailscaled started"
