# Plays customers. Each one looks at the fruit, fills the basket, and buys.
# It counts everything, and Prometheus reads the numbers on port 9000.
import collections, http.server, json, os, random, threading, time, urllib.request

SHOP = os.environ["SHOP"]                          # the address of the big door
PEOPLE = int(os.environ.get("PEOPLE", "10"))       # how many at the same time
count = collections.Counter()
lock = threading.Lock()

def ask(path, method="GET"):
    start = time.time()
    try:
        with urllib.request.urlopen(urllib.request.Request(SHOP + path, method=method), timeout=5) as r:
            body, result = r.read(), "good"
    except Exception:
        body, result = None, "bad"
    with lock:
        count["customers_requests_total", result] += 1
        count["customers_seconds_total", result] += time.time() - start
    return json.loads(body) if body else None

def customer():
    while True:
        me = f"c{random.randrange(10**9)}"
        ask("/api/info")
        fruit = ask("/api/products") or []
        for f in random.sample(fruit, min(2, len(fruit))):
            ask(f"/api/cart/{me}/{f['id']}", "POST")
        order = ask(f"/api/buy/{me}", "POST")
        with lock:
            count["customers_orders_total", "good" if order else "bad"] += 1
        time.sleep(random.random())

class Numbers(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        with lock:
            text = "".join(f'{name}{{result="{r}"}} {v}\n' for (name, r), v in sorted(count.items()))
        self.send_response(200); self.send_header("Content-Type", "text/plain; version=0.0.4"); self.end_headers(); self.wfile.write(text.encode())
    def log_message(self, *a): pass

for name in ("customers_requests_total", "customers_orders_total"):
    for r in ("good", "bad"):
        count[name, r] = 0
for _ in range(PEOPLE):
    threading.Thread(target=customer, daemon=True).start()
http.server.ThreadingHTTPServer(("", 9000), Numbers).serve_forever()
