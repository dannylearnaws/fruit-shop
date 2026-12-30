#!/bin/bash
# Do what the plan says, and wait until it is finished
# Usage: ./go.sh dev 5
set -euo pipefail
STACK=fruit-$1

aws cloudformation execute-change-set --stack-name $STACK --change-set-name plan-$2
echo "$STACK: building ..."
STATUS=IN_PROGRESS
while [[ $STATUS == *IN_PROGRESS ]]; do
  sleep 10
  STATUS=$(aws cloudformation describe-stacks --stack-name $STACK --query 'Stacks[0].StackStatus' --output text)
done
echo "$STACK: $STATUS"

# rolled back? Then this was not a success.
[[ $STATUS == CREATE_COMPLETE || $STATUS == UPDATE_COMPLETE ]]
