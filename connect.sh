#!/bin/bash
# Connects the shop clusters with the control cluster. You can run it again at any time.
set -euo pipefail
cd "$(dirname "$0")"
F=$(terraform -chdir=infra output -json facts)
get() { jq -r "$1" <<< "$F"; }

aws eks update-kubeconfig --name control --alias control > /dev/null
WATCHER=$(kubectl --context control -n watch get service prometheus -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

for C in ${*:-$(get '.shops | keys[]')}; do
  # 1. the namespace, and the password of the database (it must never be in Git)
  aws eks update-kubeconfig --name $C --alias $C > /dev/null
  kubectl --context $C create namespace shop --dry-run=client -o yaml | kubectl --context $C apply -f - > /dev/null
  kubectl --context $C -n shop create secret generic database \
    --from-literal=DB_URL="jdbc:postgresql://$(get .database.host):5432/shop" \
    --from-literal=DB_USER=shop --from-literal=DB_PASSWORD="$(get .database.password)" \
    --dry-run=client -o yaml | kubectl --context $C apply -f - > /dev/null

  # 2. the controller that brings our pods to the one big door
  helm --kube-context $C upgrade --install door aws-load-balancer-controller \
    --repo https://aws.github.io/eks-charts --version 3.8.0 -n kube-system \
    --set clusterName=$C,region=eu-north-1,vpcId=$(get .network),replicaCount=1 \
    --set enableServiceMutatorWebhook=false,serviceAccount.name=door \
    --set "serviceAccount.annotations.eks\.amazonaws\.com/role-arn=$(get ".shops[\"$C\"].role")" > /dev/null

  # 3. tell Argo CD about this cluster
  [ $C = shop-1 ] && GROUP=first || GROUP=all
  kubectl --context control apply -f - > /dev/null <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: $C
  namespace: argocd
  labels: { argocd.argoproj.io/secret-type: cluster, shop: "yes", group: $GROUP, size: $(get ".shops[\"$C\"].size") }
  annotations:
    registry: $(get .registry)
    door: $(get .door)
    watcher: $WATCHER
stringData:
  name: $C
  server: $(get ".shops[\"$C\"].server")
  config: |
    { "awsAuthConfig": { "clusterName": "$C" }, "tlsClientConfig": { "caData": "$(get ".shops[\"$C\"].ca")" } }
EOF
  echo "$C is connected"
done
kubectl config use-context control > /dev/null
