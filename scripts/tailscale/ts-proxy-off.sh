#!/system/bin/sh
# Remove the proxy immediately (no reboot needed).
settings put global http_proxy :0
settings delete global global_http_proxy_host
settings delete global global_http_proxy_port
settings delete global global_http_proxy_exclusion_list
settings delete global http_proxy
echo "proxy OFF"
