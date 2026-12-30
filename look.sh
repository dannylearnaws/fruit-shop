#!/bin/bash
# Shows every 10 seconds, how many servers and pods of a cluster work.
# Usage: ./look.sh shop-3 shop-4        (stop it with Ctrl + C)
while true; do
  LINE=$(date +%T)
  for C in "$@"; do
    SERVERS=$(kubectl --context $C get nodes --no-headers 2> /dev/null | grep -cw Ready)
    PODS=$(kubectl --context $C -n shop get pods --no-headers 2> /dev/null | grep -v reporter | grep -c ' 1/1 ')
    LINE="$LINE   $C: $SERVERS server, $PODS pods"
  done
  echo "$LINE"
  sleep 9
done
