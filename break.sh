#!/bin/bash
# Switches off all servers of a cluster. Like a fire in the server room.
# Usage: ./break.sh shop-3 shop-4
for C in "$@"; do
  SERVERS=$(aws ec2 describe-instances --output text \
    --filters Name=tag:eks:cluster-name,Values=$C Name=instance-state-name,Values=running \
    --query 'Reservations[].Instances[].InstanceId')
  aws ec2 terminate-instances --instance-ids $SERVERS > /dev/null
  echo "$(date +%T)  $C: $(wc -w <<< "$SERVERS") server switched off"
done
