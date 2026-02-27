==========================
GOAL
==========================

Just observe source and destination fields.


== TEST

Run a test server

python3 -m http.server 8080



Send request (from another machine)

curl http://192.168.1.13:8080



Observer logs

sudo journalctl -f | grep CURL_TEST

or

sudo dmesg -w | grep CURL_TEST