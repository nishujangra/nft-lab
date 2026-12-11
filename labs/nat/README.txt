==========================
GOAL
==========================

Understand SNAT, masquerade and DNAT, and how SNAT and masquerade are different.


== SETUP

Three containers, two networks:

   lan (10.0.1.2) <-> (10.0.1.1) router (192.0.2.1) <-> (192.0.2.2) wan

lan    = machine on your private network
router = linux box doing nat (rules go here)
wan    = "the internet". It has NO route back to 10.0.1.0/24

lan and wan both run a web server that replies with the client ip it saw.

Start:

   cd labs/nat
   docker compose up -d --build

Apply a rule file on router:

   ./apply.sh 01-snat.nft

Stop:

   docker compose down

Needs Docker 28+ (tested on Docker 29, Linux).
Everything runs inside containers. Your host ruleset is not touched.


== TEST 0: NO NAT

1. Clear rules:

   ./apply.sh 00-no-nat.nft

2. lan -> wan:

   docker compose exec lan curl -sS --max-time 3 http://192.0.2.2/

3. Observe on wan (run before step 2):

   docker compose exec wan tcpdump -ni eth0 tcp port 80


== EXPECTED OUTPUT

curl: (28) Connection timed out after 3002 milliseconds

IP 10.0.1.2.35810 > 192.0.2.2.80: Flags [S], seq 780046941, win 64240, ...
IP 10.0.1.2.35810 > 192.0.2.2.80: Flags [S], seq 780046941, win 64240, ...
IP 10.0.1.2.35810 > 192.0.2.2.80: Flags [S], seq 780046941, win 64240, ...


== Analysis

SYN reaches wan, so router forwarding works.
wan has no route to 10.0.1.2, so it can not reply.
Same SYN is sent again and again.


== TEST 1: SNAT

1. Apply:

   ./apply.sh 01-snat.nft

2. lan -> wan:

   docker compose exec lan curl -sS http://192.0.2.2/

3. Check conntrack on router:

   docker compose exec router conntrack -L


== EXPECTED OUTPUT

wan-server saw client 192.0.2.1

tcp 6 100 SYN_SENT src=10.0.1.2 dst=192.0.2.2 sport=35810 dport=80 [UNREPLIED] src=192.0.2.2 dst=10.0.1.2 sport=80 dport=35810 mark=0 use=1
tcp 6 119 TIME_WAIT src=10.0.1.2 dst=192.0.2.2 sport=45028 dport=80 src=192.0.2.2 dst=192.0.2.1 sport=80 dport=45028 [ASSURED] mark=0 use=1


== Analysis

wan sees 192.0.2.1, not 10.0.1.2.

Each conntrack line has two halves:
- first  src/dst = packet as lan sent it
- second src/dst = how the reply will look

Second line: reply goes to 192.0.2.1 -> that is the snat.

First line is the old failed try from TEST 0.
It was created before the rule, so it is NOT translated (dst=10.0.1.2).
nat rules only run for the first packet of a connection.


== TEST 2: MASQUERADE

1. Apply:

   ./apply.sh 02-masquerade.nft

2. lan -> wan:

   docker compose exec lan curl -sS http://192.0.2.2/


== EXPECTED OUTPUT

wan-server saw client 192.0.2.1


== Analysis

Same result as snat.
Difference shows only when router address changes (TEST 3).


== TEST 3: ROUTER GETS A NEW ADDRESS

Like your ISP giving a new IP.

1. Make a connection with masquerade, then check conntrack:

   docker compose exec router conntrack -F
   ./apply.sh 02-masquerade.nft
   docker compose exec lan curl -sS http://192.0.2.2/
   docker compose exec router conntrack -L

2. Change router address 192.0.2.1 -> 192.0.2.50:

   docker compose exec router ip addr flush dev wan0
   docker compose exec router ip addr add 192.0.2.50/24 dev wan0
   docker compose exec wan ip neigh flush all

3. Check conntrack again, then try again:

   docker compose exec router conntrack -L
   docker compose exec lan curl -sS --max-time 3 http://192.0.2.2/

4. Now same with snat:

   ./apply.sh 01-snat.nft
   docker compose exec lan curl -sS --max-time 3 http://192.0.2.2/


== EXPECTED OUTPUT

step 1:
tcp 6 119 TIME_WAIT src=10.0.1.2 dst=192.0.2.2 sport=56908 dport=80 src=192.0.2.2 dst=192.0.2.1 sport=80 dport=56908 [ASSURED] mark=0 use=1
conntrack v1.4.8 (conntrack-tools): 1 flow entries have been shown.

step 3:
conntrack v1.4.8 (conntrack-tools): 0 flow entries have been shown.
wan-server saw client 192.0.2.50

step 4:
curl: (28) Connection timed out after 3002 milliseconds


== Analysis

masquerade:
- entry is deleted when the address it used is removed
- next connection uses the new address 192.0.2.50 automatically

snat:
- rule still says 192.0.2.1, router does not own it anymore
- wan replies to 192.0.2.1, nobody answers ARP, connection hangs
- no error anywhere

Try this too: do step 1 with 01-snat.nft instead.
After renumber the snat entry is still there (dst=192.0.2.1).
snat entries stay until timeout (up to 5 days for idle tcp).


== WHY "ip neigh flush" IN STEP 2

Without it, snat to the old address still works:

   wan-server saw client 192.0.2.1

wan still has 192.0.2.1 -> router MAC in its ARP cache.
Reply goes to router anyway, conntrack de-nats it,
it does not check if 192.0.2.1 is still local.
Real ISP would route old address somewhere else, so we flush.


== TEST 4: DNAT (PORT FORWARD)

1. Put address back and apply:

   docker compose exec router ip addr flush dev wan0
   docker compose exec router ip addr add 192.0.2.1/24 dev wan0
   docker compose exec wan ip neigh flush all
   ./apply.sh 03-dnat.nft

2. wan -> router:8080:

   docker compose exec wan curl -sS http://192.0.2.1:8080/

3. Check conntrack:

   docker compose exec router conntrack -L -p tcp --dport 8080


== EXPECTED OUTPUT

lan-server saw client 192.0.2.2

tcp 6 119 TIME_WAIT src=192.0.2.2 dst=192.0.2.1 sport=57508 dport=8080 src=10.0.1.2 dst=192.0.2.2 sport=80 dport=57508 [ASSURED] mark=0 use=1


== Analysis

lan-server sees the real client 192.0.2.2.
dnat only changes destination, source is kept.

Reply half: src=10.0.1.2 sport=80 -> that is the dnat.


== TEST 5: HAIRPIN

lan uses the public address of its own service.

1. With 03-dnat.nft still applied:

   docker compose exec lan curl -sS --max-time 3 http://192.0.2.1:8080/

2. Apply hairpin rules and try again:

   ./apply.sh 04-hairpin.nft
   docker compose exec lan curl -sS http://192.0.2.1:8080/


== EXPECTED OUTPUT

step 1:
curl: (7) Failed to connect to 192.0.2.1 port 8080 after 0 ms: Could not connect to server

step 2:
lan-server saw client 10.0.1.1


== Analysis

step 1: rule matches only iifname "wan0", so no dnat.
Packet goes to router itself, nothing listens on 8080, router sends RST.

step 2: dnat for everyone + masquerade on lan0 for dnat traffic.
Reply has to go back via router, so server sees 10.0.1.1.


== EXPLANATION

snat       = change source, after routing (postrouting), to a fixed address
masquerade = change source, after routing, to whatever address wan0 has now
dnat       = change destination, before routing (prerouting)

nat is decided once per connection.
conntrack handles every later packet, both directions.
Changing a rule does not change open connections. Use conntrack -F in the lab.
