#!/system/bin/sh
# Clear the proxy and stop tailscaled. Run as root.
# The frame's toolbox has no awk, so ps output is parsed with plain sh 'read'.
settings put global http_proxy :0
ps | while read u p rest; do case "$rest" in *tailscaled*) kill "$p";; esac; done
echo "proxy cleared, tailscaled stopped"
