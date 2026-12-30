#!/usr/bin/env python3
"""Many customers visit the shop. Every 5 seconds: how was it?
Usage: ./customers.py production [how many]"""
import collections, http.client, json, random, subprocess, sys, threading, time

stage = sys.argv[1]
people = int(sys.argv[2]) if len(sys.argv) > 2 else 20
query = "Stacks[0].Outputs[?OutputKey=='Address'].OutputValue"
shop = subprocess.check_output(["aws", "cloudformation", "describe-stacks", "--stack-name", "fruit-" + stage,
                                "--query", query, "--output", "text"], text=True).strip().removeprefix("http://")
seen = collections.Counter()


def customer():
    line = None
    while True:
        try:
            line = line or http.client.HTTPConnection(shop, timeout=6)
            line.request("GET", "/api/info")                          # look around
            info = json.loads(line.getresponse().read())
            seen["zone " + info["zone"]] += 1
            line.request("POST", f"/api/buy/{random.randint(1, 5)}")   # buy something
            answer = line.getresponse()
            answer.read()
            seen["good" if answer.status == 200 else "bad"] += 1
        except Exception:
            seen["bad"] += 1
            line = None                                               # hang up, call again
        time.sleep(random.uniform(0.5, 1.5))


for _ in range(people):
    threading.Thread(target=customer, daemon=True).start()

while True:
    seen.clear()
    time.sleep(5)
    s = dict(seen)
    zones = "  ".join(f"{z}: {s.get('zone ' + z, 0):3}" for z in "abc")
    print(time.strftime("%H:%M:%S"), f" good: {s.get('good', 0):3}  bad: {s.get('bad', 0):3}   zone {zones}", flush=True)
