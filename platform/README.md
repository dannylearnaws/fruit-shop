# The platform: dev, staging, production

One shop, three stages, built with CloudFormation.

| File | What is in it |
|---|---|
| `setup.yaml` | the first stack: storehouse, robots, builder. You start it once, by hand. |
| `templates/main.yaml` | the big template. It calls the four small ones: |
| `templates/network.yaml` | network in three zones, with three firewalls |
| `templates/database.yaml` | the database (staging and production; dev has a small one on its server) |
| `templates/shop.yaml` | load balancer and servers |
| `templates/watch.yaml` | alarms, and a page with pictures |
| `stages/` | normally empty. After an accident: the snapshot to start from |
| `plan.sh`, `go.sh`, `try.sh` | make a plan, do it, try the shop |
| `../.github/workflows/platform.yaml` | the pipeline: test, dev, staging, plan, production |
| `../.github/workflows/rescue.yaml` | the short way after an accident: only production |
| `customers.py`, `zone.sh` | for our tests: many customers, and a zone that fails |
| `shop/` | the Java program |

A push changes dev first, then staging. Production waits until a person says yes.

This is a practice project. **It costs money while it is running.** Delete it at the end: see the workbook.

Every push to this folder starts the pipeline: test, dev, staging, plan, production.
