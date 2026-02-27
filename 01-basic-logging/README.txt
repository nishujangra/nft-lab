==========================
GOAL
==========================

Just observe source and destination fields.


== TEST

Run a test server

python3 -m http.server 8080



Send request (from another machine)

curl http://<ip></ip>:8080



Observer logs

sudo journalctl -f