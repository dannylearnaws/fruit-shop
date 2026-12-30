# Plays customers. Each one looks at the fruit, fills the basket, and buys.
# It counts everything, and Prometheus reads the numbers on port 9000.
import collections, http.client, http.server, json, os, random, threading, time, urllib.parse

SHOP = os.environ["SHOP"]                          # the address of the big door
PEOPLE = int(os.environ.get("PEOPLE", "10"))       # how many at the same time
count = collections.Counter()
lock = threading.Lock()

mine = threading.local()                           # every customer keeps one open line, like a browser

def ask(path, method="GET"):
    start = time.time()
    try:
        if not getattr(mine, "line", None):
            mine.line = http.client.HTTPConnection(urllib.parse.urlparse(SHOP).netloc, timeout=5)
        mine.line.request(method, path)
        answer = mine.line.getresponse()
        body = answer.read()
        result = "good" if answer.status < 400 else "bad"
    except Exception:
        body, result, mine.line = None, "bad", None   # next time with a new line
    with lock:
        count["customers_requests_total", result] += 1
        count["customers_seconds_total", result] += time.time() - start
    return json.loads(body) if body and result == "good" else None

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
