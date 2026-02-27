Source port filtering


test this


request will reach the server but the reply won't come



== TEST

1. Run a test server:

   python3 -m http.server 8080


2. Send request from another machine:

   curl http://192.168.1.13:8080


3. Observe logs:

   sudo journalctl -f | grep CURL_TEST

   # or

   sudo dmesg -w | grep CURL_TEST




this is where concept becomse crystal clear