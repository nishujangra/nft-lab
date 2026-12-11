#!/bin/sh
set -eu

# router : renames interfaces to lan0 / wan0
# lan    : default route via router, runs web server
# wan    : no route back to 10.0.1.0/24, runs web server

iface_with() { ip -o -4 addr show | awk -v ip="$1" '$4 ~ "^"ip"/" {print $2}'; }

rename() {
    cur=$(iface_with "$1")
    [ "$cur" = "$2" ] && return 0
    ip link set dev "$cur" down
    ip link set dev "$cur" name "$2"
    ip link set dev "$2" up
}

case "$ROLE" in
router)
    rename 10.0.1.1 lan0
    rename 192.0.2.1 wan0
    ip route del default 2>/dev/null || true
    echo "router ready: lan0=10.0.1.1 wan0=192.0.2.1"
    exec sleep infinity
    ;;
lan)
    ip route replace default via 10.0.1.1
    exec python3 /usr/local/bin/server.py
    ;;
wan)
    # internet does not know about your private network
    ip route del default 2>/dev/null || true
    exec python3 /usr/local/bin/server.py
    ;;
*)
    echo "unknown ROLE: $ROLE" >&2
    exit 1
    ;;
esac
