#!/bin/bash
# Make a plan: what would change in this stage?
# Usage: ./plan.sh dev 5        (the stage, and the version of the shop)
set -euo pipefail
cd "$(dirname "$0")"
STAGE=$1 VERSION=$2 STACK=fruit-$1

# the storehouse and the builder come from our first stack
from_setup() { aws cloudformation describe-stacks --stack-name fruit-setup --output text \
  --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue"; }
STORE=$(from_setup Store)
BUILDER=$(from_setup Builder)

# put all templates into the storehouse
aws cloudformation package --template-file templates/main.yaml \
  --s3-bucket "$STORE" --s3-prefix templates --output-template-file /tmp/main.yaml > /dev/null

# is the stack already there? Then we change it, and the alarm watches us.
TYPE=CREATE WATCH=()
if aws cloudformation describe-stacks --stack-name $STACK --query 'Stacks[0].StackStatus' --output text 2>/dev/null | grep -qv REVIEW; then
  TYPE=UPDATE
  ALARM=$(aws cloudwatch describe-alarms --alarm-names $STACK-errors --query 'MetricAlarms[0].AlarmArn' --output text)
  WATCH=(--rollback-configuration "RollbackTriggers=[{Arn=$ALARM,Type=AWS::CloudWatch::Alarm}],MonitoringTimeInMinutes=3")
fi

aws cloudformation create-change-set --stack-name $STACK --change-set-name plan-$VERSION \
  --change-set-type $TYPE --template-body file:///tmp/main.yaml --role-arn "$BUILDER" \
  --capabilities CAPABILITY_NAMED_IAM --include-nested-stacks "${WATCH[@]}" \
  --parameters ParameterKey=Stage,ParameterValue=$STAGE ParameterKey=Version,ParameterValue=$VERSION \
    ParameterKey=Store,ParameterValue=$STORE \
    ParameterKey=RestoreFrom,ParameterValue="$(jq -r .RestoreFrom stages/$STAGE.json)" > /dev/null
aws cloudformation wait change-set-create-complete --stack-name $STACK --change-set-name plan-$VERSION

# show the plan, also of the four smaller stacks
show() {
  aws cloudformation describe-change-set --change-set-name "$1" --output json |
    jq -r '.Changes[].ResourceChange | select(.ResourceType != "AWS::CloudFormation::Stack") |
           [.Action, .LogicalResourceId, .ResourceType, "replace: " + (.Replacement // "-")] | @tsv'
  for SMALL in $(aws cloudformation describe-change-set --change-set-name "$1" --output json |
                 jq -r '.Changes[].ResourceChange.ChangeSetId // empty'); do show "$SMALL"; done
}
echo "Plan for $STAGE, version $VERSION:"
show "$(aws cloudformation describe-change-set --stack-name $STACK --change-set-name plan-$VERSION --query ChangeSetId --output text)" | column -t -s $'\t'
