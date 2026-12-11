==========================
NFT LAB
==========================

A minimal lab to understand how source and destination IP/ports work in nftables.

=== WARNING

This lab is for learning in a VM/test environment only.
Examples in this repo use `flush ruleset`, which removes existing nftables rules.
Do not run these rules directly on a production host.


=== CONCEPTS


== Case 1: You Host a Service (e.g., port 8080) (nftables on server perspective)

Incoming request (input chain)

SRC = client_ip
SPT = random
DST = your_ip
DPT = 8080

So in input:
- tcp dport 8080 → matches client requests
- tcp sport 8080 → ❌ does NOT match (because SPT is random)


Reply packet (output chain)

SRC = your_ip
SPT = 8080
DST = client_ip
DPT = random

So in output:
- tcp sport 8080 → matches replies
- tcp dport 8080 → ❌ does NOT match (because DPT is random)


== Case 2: You Are the Client (you curl remote:8080) (nftables on client perspective)

You run:

curl http://remote:8080

Outgoing request (output chain)

SRC = your_ip
SPT = random
DST = remote_ip
DPT = 8080

So in output:
- tcp dport 8080 → matches request
- tcp sport 8080 → ❌ does NOT match

Incoming reply (input chain)

SRC = remote_ip
SPT = 8080
DST = your_ip
DPT = random

So in input:
- tcp sport 8080 → matches reply
-  tcp dport 8080 → ❌ does NOT match
