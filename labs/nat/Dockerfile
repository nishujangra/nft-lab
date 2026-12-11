FROM alpine:3.20

RUN apk add --no-cache nftables conntrack-tools iproute2 python3 curl tcpdump

COPY server.py /usr/local/bin/server.py
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
