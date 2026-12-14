#!/system/bin/sh
# Route only IP-address traffic (tailnet 100.x, subnet-routed LANs) through tailscaled.
# Hostnames always end in a letter, so they match the bypass list and go direct
# (tailscaled on Android has no DNS resolver).
# Android 6 loads the bypass list at boot: REBOOT after running this, then run ts-start.sh.
settings delete global http_proxy
settings put global global_http_proxy_host 127.0.0.1
settings put global global_http_proxy_port 1055
settings put global global_http_proxy_exclusion_list '*a,*b,*c,*d,*e,*f,*g,*h,*i,*j,*k,*l,*m,*n,*o,*p,*q,*r,*s,*t,*u,*v,*w,*x,*y,*z'
echo "proxy with bypass saved - reboot to apply"
