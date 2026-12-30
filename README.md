# Lena's fruit shop

A small shop in five Spring Boot programs. It runs on ten Kubernetes clusters in AWS.

| Folder | What is in it |
| --- | --- |
| `services` | the Java code |
| `gitops` | what should run in the clusters (Argo CD reads this) |
| `hub` | the control cluster: Argo CD, Prometheus, Grafana |
| `infra` | Terraform: network, ten clusters, database, load balancer |

Build it yourself: the workbook of the course shows every step. You need your own copy (fork) of this repository.

This is a practice project. **It costs money while it is running.** Delete it at the end: see the workbook.
