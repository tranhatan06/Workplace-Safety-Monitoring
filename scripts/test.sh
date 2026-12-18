#!/usr/bin/env bash
# Phase 1: Verification test script for foundation resources (S3, DynamoDB, SNS, tags).
# Usage:
#   ./scripts/test.sh                # Verify resources, schema, encryption, tags
#   ./scripts/test.sh --publish-sns  # Also send a test alert email via SNS

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/common.sh"

PUBLISH_SNS=false
if [[ "${1:-}" == "--publish-sns" ]]; then
  PUBLISH_SNS=true
fi

load_aws_identity

echo ""
echo "=== [Test 1/3] Verifying Amazon S3 Bucket: ${S3_BUCKET} ==="
aws s3api head-bucket --bucket "${S3_BUCKET}" --region "${AWS_REGION}"
echo "[PASS] Bucket exists."

echo -n "Prefixes : "
aws s3api list-objects-v2 \
  --bucket "${S3_BUCKET}" \
  --region "${AWS_REGION}" \
  --query 'Contents[].Key' \
  --output text

echo -n "Encrypt  : "
aws s3api get-bucket-encryption \
  --bucket "${S3_BUCKET}" \
  --region "${AWS_REGION}" \
  --query 'ServerSideEncryptionConfiguration.Rules[0].ApplyServerSideEncryptionByDefault.SSEAlgorithm' \
  --output text

echo -n "PubBlock : "
aws s3api get-public-access-block \
  --bucket "${S3_BUCKET}" \
  --region "${AWS_REGION}" \
  --query 'PublicAccessBlockConfiguration' \
  --output json | tr -d '\n'
echo ""

echo -n "S3 Tags  : "
aws s3api get-bucket-tagging \
  --bucket "${S3_BUCKET}" \
  --region "${AWS_REGION}" \
  --query 'TagSet[].[Key,Value]' \
  --output text | tr '\n' ' '
echo ""

echo ""
echo "=== [Test 2/3] Verifying Amazon DynamoDB Table: ${DDB_TABLE_NAME} ==="
DDB_INFO="$(aws dynamodb describe-table \
  --table-name "${DDB_TABLE_NAME}" \
  --region "${AWS_REGION}" \
  --query '{Status:Table.TableStatus,Billing:Table.BillingModeSummary.BillingMode,Keys:Table.KeySchema,GSI:Table.GlobalSecondaryIndexes[].IndexName}' \
  --output json)"
echo "${DDB_INFO}"

DDB_ARN="$(aws dynamodb describe-table \
  --table-name "${DDB_TABLE_NAME}" \
  --region "${AWS_REGION}" \
  --query 'Table.TableArn' \
  --output text)"
echo -n "DDB Tags : "
aws dynamodb list-tags-of-resource \
  --region "${AWS_REGION}" \
  --resource-arn "${DDB_ARN}" \
  --query 'Tags[].[Key,Value]' \
  --output text | tr '\n' ' '
echo ""

echo ""
echo "=== [Test 3/3] Verifying Amazon SNS Topic: ${SNS_TOPIC_NAME} ==="
SNS_TOPIC_ARN="arn:aws:sns:${AWS_REGION}:${ACCOUNT_ID}:${SNS_TOPIC_NAME}"
aws sns get-topic-attributes \
  --region "${AWS_REGION}" \
  --topic-arn "${SNS_TOPIC_ARN}" \
  --query 'Attributes.{TopicArn:TopicArn,ConfirmedSubs:SubscriptionsConfirmed,PendingSubs:SubscriptionsPending}' \
  --output json

echo -n "SNS Tags : "
aws sns list-tags-for-resource \
  --region "${AWS_REGION}" \
  --resource-arn "${SNS_TOPIC_ARN}" \
  --query 'Tags[].[Key,Value]' \
  --output text | tr '\n' ' '
echo ""

if [[ "${PUBLISH_SNS}" == "true" ]]; then
  echo "[TEST] Publishing Phase 1 test message to SNS..."
  MSG_ID="$(aws sns publish \
    --region "${AWS_REGION}" \
    --topic-arn "${SNS_TOPIC_ARN}" \
    --subject "[TEST] PPE Safety Monitoring - Phase 1 SNS Check" \
    --message "Phase 1 foundation SNS test from region ${AWS_REGION} at $(date -u '+%Y-%m-%d %H:%M:%S UTC')." \
    --query 'MessageId' \
    --output text)"
  echo "[PASS] Published test SNS message. MessageId=${MSG_ID}"
fi

echo ""
echo "[ALL PASS] Phase 1 foundation resources verified successfully."
