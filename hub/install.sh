#!/bin/bash
# Puts Argo CD, Prometheus and Grafana into the control cluster.
# Usage: hub/install.sh 203.0.113.7/32     (only this address may open the pages)
set -euo pipefail
cd "$(dirname "$0")"
ME=${1:?Which address may look? For example 203.0.113.7/32}

aws eks update-kubeconfig --name control --alias control > /dev/null
kubectl config use-context control > /dev/null

# 1. the watchers: Prometheus and Grafana
kubectl apply -f prometheus.yaml
kubectl -n watch create configmap dashboards --from-file world.json --dry-run=client -o yaml | kubectl apply -f -
helm upgrade --install grafana grafana --repo https://grafana-community.github.io/helm-charts \
  --version 15.7.1 -n watch -f grafana.yaml > /dev/null

# 2. the captain: Argo CD
helm upgrade --install argocd argo-cd --repo https://argoproj.github.io/argo-helm \
  --version 10.20.15 -n argocd --create-namespace -f argocd.yaml > /dev/null

# 3. a door for each page, but only for your own address
sed "s#WHO-MAY-LOOK#$ME#" doors.yaml | kubectl apply -f -

# 4. the customers get the address of the shop
SHOP=$(terraform -chdir=../infra output -raw shop)
kubectl -n watch create configmap shop-address --from-literal SHOP=$SHOP --dry-run=client -o yaml | kubectl apply -f -
kubectl -n watch create configmap customers-code --from-file customers/customers.py --dry-run=client -o yaml | kubectl apply -f -

kubectl -n argocd rollout status deployment argocd-server --timeout 5m
kubectl -n watch rollout status deployment grafana --timeout 5m

# 5. wait until AWS has built the doors, then show the three addresses
kubectl -n argocd wait service captain --for jsonpath='{.status.loadBalancer.ingress[0].hostname}' --timeout 3m > /dev/null
kubectl -n watch  wait service eyes    --for jsonpath='{.status.loadBalancer.ingress[0].hostname}' --timeout 3m > /dev/null
echo "Argo CD: http://$(kubectl -n argocd get service captain -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
echo "Grafana: http://$(kubectl -n watch get service eyes -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
echo "Shop:    $SHOP"
