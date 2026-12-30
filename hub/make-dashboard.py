# Writes the Grafana page world.json. Run it, if you want to change the page.
import json, pathlib
P = []; ID = 0
def panel(kind, title, x, y, w, h, *queries, unit="short", opts=None, color=None, over=None, steps=None, mappings=None, minmax=None):
    global ID; ID += 1
    d = {"unit": unit, "color": {"mode": color or "palette-classic"}}
    if steps: d["thresholds"] = {"mode": "absolute", "steps": [{"color": c, "value": v} for v, c in steps]}; d["color"] = {"mode": "thresholds"}
    if color == "fixed-green": d["color"] = {"mode": "fixed", "fixedColor": "green"}
    if mappings: d["mappings"] = mappings
    if minmax: d["min"], d["max"] = minmax
    if kind == "timeseries": d["custom"] = {"lineWidth": 2, "fillOpacity": 15, "showPoints": "never"}
    P.append({"id": ID, "type": kind, "title": title, "gridPos": {"x": x, "y": y, "w": w, "h": h},
              "datasource": {"type": "prometheus", "uid": "prom"},
              "targets": [{"refId": chr(65 + i), "expr": q, "legendFormat": l, "instant": kind != "timeseries", "range": kind == "timeseries"} for i, (q, l) in enumerate(queries)],
              "fieldConfig": {"defaults": d, "overrides": over or []}, "options": opts or {}})
big = {"reduceOptions": {"calcs": ["lastNotNull"]}, "colorMode": "background", "graphMode": "none", "textMode": "value_and_name", "justifyMode": "center"}
one = dict(big, textMode="value")
up = 'up{job="shop"} == 1'
names = " or ".join(f'label_replace(vector(0), "cluster", "shop-{i}", "", "")' for i in range(1, 10))
panel("stat", "Clusters with a working shop", 0, 0, 5, 5, (f'count(count by (cluster) ({up})) or vector(0)', ""), opts=one, steps=[(None, "red"), (7, "orange"), (9, "green")])
panel("stat", "Pods of the shop", 5, 0, 5, 5, (f'count({up}) or vector(0)', ""), opts=one, steps=[(None, "red"), (80, "orange"), (100, "green")])
panel("stat", "Questions per second", 10, 0, 5, 5, ('sum(rate(customers_requests_total[30s]))', ""), opts=one, steps=[(None, "blue")])
panel("stat", "Orders", 15, 0, 4, 5, ('sum(customers_orders_total{result="good"})', ""), opts=one, steps=[(None, "purple")])
panel("stat", "Errors in the last 5 minutes", 19, 0, 5, 5, ('round(sum(increase(customers_requests_total{result="bad"}[5m])))', ""), opts=one, steps=[(None, "green"), (1, "orange"), (100, "red")])
panel("stat", "Working pods in every cluster", 0, 5, 24, 6, (f'sort_by_label(count by (cluster) ({up}) or ({names}), "cluster")', "{{cluster}}"), opts=big, steps=[(None, "red"), (1, "orange"), (10, "green")])
panel("timeseries", "Working pods, by cluster", 0, 11, 12, 9, (f'count by (cluster) ({up})', "{{cluster}}"))
panel("timeseries", "Who answers the customers? (answers per second)", 12, 11, 12, 9, ('sum by (cluster) (rate(http_server_requests_seconds_count{service="web", uri=~"/api.*"}[30s]))', "{{cluster}}"))
panel("timeseries", "Good and bad answers per second", 0, 20, 12, 8, ('sum by (result) (rate(customers_requests_total[30s]))', "{{result}}"),
      over=[{"matcher": {"id": "byName", "options": n}, "properties": [{"id": "color", "value": {"mode": "fixed", "fixedColor": c}}]} for n, c in (("good", "green"), ("bad", "red"))])
panel("timeseries", "How long does an answer take?", 12, 20, 12, 8, ('sum(rate(customers_seconds_total{result="good"}[30s])) / sum(rate(customers_requests_total{result="good"}[30s]))', "average"), unit="s")
panel("timeseries", "Errors by cluster (per second)", 0, 28, 12, 8, ('sum by (cluster) (rate(http_server_requests_seconds_count{service="web", outcome="SERVER_ERROR"}[30s]))', "{{cluster}}"))
panel("table", "Alarms", 12, 28, 12, 8, ('sum by (alertname, cluster) (ALERTS{alertstate="firing"})', ""), opts={"showHeader": True})
P[-1]["targets"][0]["format"] = "table"
P[-1]["transformations"] = [{"id": "organize", "options": {"excludeByName": {"Time": True, "Value": True}, "renameByName": {"alertname": "alarm"}}}]
page = {"uid": "world", "title": "Our ten clusters", "schemaVersion": 41, "refresh": "5s", "time": {"from": "now-10m", "to": "now"}, "timezone": "browser", "panels": P}
pathlib.Path(__file__).with_name("world.json").write_text(json.dumps(page, indent=1))
