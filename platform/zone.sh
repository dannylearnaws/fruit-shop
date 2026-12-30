#!/bin/bash
# Pull the plug of a whole zone: nothing comes in, nothing goes out
# Usage: ./zone.sh production a off      (and "on" again)
set -euo pipefail
STAGE=$1 ZONE=$2 WHAT=$3

VPC=$(aws ec2 describe-vpcs --filters Name=tag:Name,Values=fruit-$STAGE --query 'Vpcs[0].VpcId' --output text)
NORMAL=$(aws ec2 describe-network-acls --filters Name=vpc-id,Values=$VPC Name=default,Values=true --query 'NetworkAcls[0].NetworkAclId' --output text)

# a wall without any door: a new firewall for streets blocks everything
if [ $WHAT = off ]; then
  WALL=$(aws ec2 create-network-acl --vpc-id $VPC --query NetworkAcl.NetworkAclId --output text)
else
  WALL=$NORMAL
fi

# put it around both streets of the zone
for STREET in $(aws ec2 describe-subnets --filters Name=vpc-id,Values=$VPC "Name=availability-zone,Values=*$ZONE" --query 'Subnets[].SubnetId' --output text); do
  OLD=$(aws ec2 describe-network-acls --filters Name=association.subnet-id,Values=$STREET \
    --query "NetworkAcls[0].Associations[?SubnetId=='$STREET'].NetworkAclAssociationId" --output text)
  aws ec2 replace-network-acl-association --association-id $OLD --network-acl-id $WALL > /dev/null
done

# the old walls are not needed any more
if [ $WHAT = on ]; then
  for W in $(aws ec2 describe-network-acls --filters Name=vpc-id,Values=$VPC Name=default,Values=false --query 'NetworkAcls[].NetworkAclId' --output text); do
    aws ec2 delete-network-acl --network-acl-id $W
  done
fi
echo "$(date +%T) zone $ZONE of $STAGE is $WHAT"
