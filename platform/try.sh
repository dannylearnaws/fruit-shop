#!/bin/bash
# Be a customer: does the shop work, and is it the new version?
# Usage: ./try.sh dev 5
set -euo pipefail
SHOP=$(aws cloudformation describe-stacks --stack-name fruit-$1 --query 'Stacks[0].Outputs[?OutputKey==`Address`].OutputValue' --output text)
echo "Shop: $SHOP"

VERSION=$(curl -sf "$SHOP/api/info" | jq -r .version)
echo "Version: $VERSION"
[[ $VERSION == "$2" ]]

for i in $(seq 20); do curl -sf -X POST "$SHOP/api/buy/1" > /dev/null; done
echo "20 orders, no errors"
