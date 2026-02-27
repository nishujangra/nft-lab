==========================
GOAL
==========================

Understand how tcp sport (source port) filtering works.


== DESCRIPTION

When filtering by source port, the request packet reaches the server, but the
response packet is blocked before it returns to the client.


== TEST

1. Run a test server:

   python3 -m http.server 8080


2. Send request from another machine:

   curl http://192.168.1.13:8080


3. Observe logs:

   sudo journalctl -f | grep SPORT_

   # or

   sudo dmesg -w | grep SPORT_


== EXPECTED OUTPUT

Feb 27 15:53:51 vbox kernel: SPORT_OUTPUT 8080: IN= OUT=enp0s3 SRC=192.168.1.13 DST=192.168.1.107 LEN=60 TOS=0x00 PREC=0x00 TTL=64 ID=0 DF PROTO=TCP SPT=8080 DPT=36188 WINDOW=65160 RES=0x00 ACK SYN URGP=0

Feb 27 15:53:52 vbox kernel: SPORT_OUTPUT 8080: IN= OUT=enp0s3 SRC=192.168.1.13 DST=192.168.1.107 LEN=60 TOS=0x00 PREC=0x00 TTL=64 ID=0 DF PROTO=TCP SPT=8080 DPT=36188 WINDOW=65160 RES=0x00 ACK SYN URGP=0

Feb 27 15:53:55 vbox kernel: SPORT_OUTPUT 8080: IN= OUT=enp0s3 SRC=192.168.1.13 DST=192.168.1.107 LEN=60 TOS=0x00 PREC=0x00 TTL=64 ID=0 DF PROTO=TCP SPT=8080 DPT=45722 WINDOW=65160 RES=0x00 ACK SYN URGP=0

Feb 27 15:53:56 vbox kernel: SPORT_OUTPUT 8080: IN= OUT=enp0s3 SRC=192.168.1.13 DST=192.168.1.107 LEN=60 TOS=0x00 PREC=0x00 TTL=64 ID=0 DF PROTO=TCP SPT=8080 DPT=45722 WINDOW=65160 RES=0x00 ACK SYN URGP=0

[ 2969.408626] SPORT_OUTPUT 8080: IN= OUT=enp0s3 SRC=192.168.1.13 DST=192.168.1.107 LEN=60 TOS=0x00 PREC=0x00 TTL=64 ID=0 DF PROTO=TCP SPT=8080 DPT=38288 WINDOW=65160 RES=0x00 ACK SYN URGP=0

[ 2969.408877] SPORT_OUTPUT 8080: IN= OUT=enp0s3 SRC=192.168.1.13 DST=192.168.1.107 LEN=52 TOS=0x00 PREC=0x00 TTL=64 ID=35993 DF PROTO=TCP SPT=8080 DPT=38288 WINDOW=509 RES=0x00 ACK URGP=0

[ 2969.409659] SPORT_OUTPUT 8080: IN= OUT=enp0s3 SRC=192.168.1.13 DST=192.168.1.107 LEN=208 TOS=0x00 PREC=0x00 TTL=64 ID=35994 DF PROTO=TCP SPT=8080 DPT=38288 WINDOW=509 RES=0x00 ACK PSH URGP=0

[ 2969.409714] SPORT_OUTPUT 8080: IN= OUT=enp0s3 SRC=192.168.1.13 DST=192.168.1.107 LEN=1400 TOS=0x00 PREC=0x00 TTL=64 ID=35995 DF PROTO=TCP SPT=8080 DPT=38288 WINDOW=509 RES=0x00 ACK PSH FIN URGP=0


== EXPLANATION

Notice the SPORT_OUTPUT logs - the server tries to send response packets with
source port 8080 (SPT=8080), but these are blocked by the filter.

The key difference from dport filtering:
- dport filtering blocks incoming requests
- sport filtering blocks outgoing responses

This makes the concept of source/destination ports crystal clear.
