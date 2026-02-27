==========================
GOAL
==========================

Understand how tcp dport filtering works.


== DESCRIPTION

The server blocks incoming requests on a specific destination port.


== TEST

1. Try to send a request to port 8080:

   curl http://127.0.0.1:8080


2. Observe the result:

   It fails.


== EXPLANATION

The rule "tcp dport 8080" means:

Drop packets whose destination port is 8080

This applies to request packets (incoming traffic).
