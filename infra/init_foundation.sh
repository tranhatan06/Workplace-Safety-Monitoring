#!/usr/bin/env bash
# Phase 1: Provision foundational serverless resources on AWS Academy Learner Lab.
# Resources created:
#   1. Amazon S3 bucket with prefixes incoming/ (area-A, B, C), processed/, dashboard/
#      + SSE-S3 AES256 encryption + Block Public Access + Project/Owner tags.
#   2. Amazon DynamoDB table 'ppe-violations' (PAY_PER_REQUEST, PK=area_id, SK=timestamp,
#      GSI=event-date-index) + Project/Owner tags.
#   3. Amazon SNS topic 'ppe-safety-alerts' + Email subscription + Project/Owner tags.
#
# Hard constraints enforced:
#   - Region restricted to us-east-1 or us-west-2 (via common.sh).
#   - NO IAM users or roles are created (reuses existing LabRole in Phase 2+).
#   - Script is idempotent (safe to re-run).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck disable=SC1091
source "${REPO_ROOT}/scripts/common.sh"

load_aws_identity

if [[ -z "${ALERT_EMAIL}" ]]; then
  echo "[ERROR] ALERT_EMAIL is empty." >&2
  echo "        Set ALERT_EMAIL in .env (copy from .env.example) or run:" >&2
  echo "        ALERT_EMAIL=24110324@student.hcmute.edu.vn ./infra/init_foundation.sh" >&2
  exit 1
fi

echo ""
echo "=== [1/3] Provisioning Amazon S3 Bucket: ${S3_BUCKET} ==="
if aws s3api head-bucket --bucket "${S3_BUCKET}" --region "${AWS_REGION}" 2>/dev/null; then
  echo "[SKIP] S3 bucket '${S3_BUCKET}' already exists."
else
  # Why: AWS S3 rejects LocationConstraint=us-east-1; it must only be passed for other regions.
  if [[ "${AWS_REGION}" == "us-east-1" ]]; then
    aws s3api create-bucket \
      --bucket "${S3_BUCKET}" \
      --region "${AWS_REGION}"
  else
    aws s3api create-bucket \
      --bucket "${S3_BUCKET}" \
      --region "${AWS_REGION}" \
      --create-bucket-configuration "LocationConstraint=${AWS_REGION}"
  fi
  echo "[OK] Created S3 bucket '${S3_BUCKET}'."
fi

# Block all public access by default for security (Principle of Least Exposure).
aws s3api put-public-access-block \
  --bucket "${S3_BUCKET}" \
  --region "${AWS_REGION}" \
  --public-access-block-configuration \
    BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

# Enable default server-side encryption (SSE-S3 / AES256, zero extra KMS cost).
aws s3api put-bucket-encryption \
  --bucket "${S3_BUCKET}" \
  --region "${AWS_REGION}" \
  --server-side-encryption-configuration \
    '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

# Apply required course tags.
aws s3api put-bucket-tagging \
  --bucket "${S3_BUCKET}" \
  --region "${AWS_REGION}" \
  --tagging "TagSet=[{Key=Project,Value=${PROJECT_TAG}},{Key=Owner,Value=${OWNER_TAG}}]"

# Create logical folder prefixes so S3 Console clearly shows the structure.
for prefix in "incoming/" "incoming/area-A/" "incoming/area-B/" "incoming/area-C/" "processed/" "dashboard/"; do
  aws s3api put-object \
    --bucket "${S3_BUCKET}" \
    --region "${AWS_REGION}" \
    --key "${prefix}" \
    --content-length 0 >/dev/null
done
echo "[OK] Configured S3 encryption, Block Public Access, tags, and prefixes (incoming/, processed/, dashboard/)."

echo ""
echo "=== [2/3] Provisioning Amazon DynamoDB Table: ${DDB_TABLE_NAME} ==="
if aws dynamodb describe-table --table-name "${DDB_TABLE_NAME}" --region "${AWS_REGION}" >/dev/null 2>&1; then
  echo "[SKIP] DynamoDB table '${DDB_TABLE_NAME}' already exists."
else
  # Why PAY_PER_REQUEST: Zero idle cost between Learner Lab sessions.
  # Why PK=area_id, SK=timestamp: Fast queries per work area sorted by time.
  # Why GSI event-date-index: Fast cross-area daily/hourly aggregation for GET /stats without full table Scan.
  aws dynamodb create-table \
    --region "${AWS_REGION}" \
    --table-name "${DDB_TABLE_NAME}" \
    --billing-mode PAY_PER_REQUEST \
    --attribute-definitions \
      AttributeName=area_id,AttributeType=S \
      AttributeName=timestamp,AttributeType=S \
      AttributeName=event_date,AttributeType=S \
    --key-schema \
      AttributeName=area_id,KeyType=HASH \
      AttributeName=timestamp,KeyType=RANGE \
    --global-secondary-indexes '[
      {
        "IndexName": "event-date-index",
        "KeySchema": [
          {"AttributeName": "event_date", "KeyType": "HASH"},
          {"AttributeName": "timestamp", "KeyType": "RANGE"}
        ],
        "Projection": {"ProjectionType": "ALL"}
      }
    ]' \
    --tags \
      Key=Project,Value="${PROJECT_TAG}" \
      Key=Owner,Value="${OWNER_TAG}" >/dev/null

  echo "[WAIT] Waiting for DynamoDB table '${DDB_TABLE_NAME}' to become ACTIVE..."
  aws dynamodb wait table-exists --table-name "${DDB_TABLE_NAME}" --region "${AWS_REGION}"
  echo "[OK] Created DynamoDB table '${DDB_TABLE_NAME}'."
fi

# Ensure tags are present even if the table already existed.
DDB_TABLE_ARN="$(aws dynamodb describe-table \
  --table-name "${DDB_TABLE_NAME}" \
  --region "${AWS_REGION}" \
  --query 'Table.TableArn' \
  --output text)"
aws dynamodb tag-resource \
  --region "${AWS_REGION}" \
  --resource-arn "${DDB_TABLE_ARN}" \
  --tags Key=Project,Value="${PROJECT_TAG}" Key=Owner,Value="${OWNER_TAG}"
echo "[OK] Verified DynamoDB tags on ${DDB_TABLE_ARN}."

echo ""
echo "=== [3/3] Provisioning Amazon SNS Topic: ${SNS_TOPIC_NAME} ==="
# create-topic is idempotent when the topic name matches.
SNS_TOPIC_ARN="$(aws sns create-topic \
  --region "${AWS_REGION}" \
  --name "${SNS_TOPIC_NAME}" \
  --tags Key=Project,Value="${PROJECT_TAG}" Key=Owner,Value="${OWNER_TAG}" \
  --query 'TopicArn' \
  --output text)"

aws sns tag-resource \
  --region "${AWS_REGION}" \
  --resource-arn "${SNS_TOPIC_ARN}" \
  --tags Key=Project,Value="${PROJECT_TAG}" Key=Owner,Value="${OWNER_TAG}"

# Subscribe ALERT_EMAIL only if not already subscribed (prevents duplicate confirmation emails).
EXISTING_SUB="$(aws sns list-subscriptions-by-topic \
  --region "${AWS_REGION}" \
  --topic-arn "${SNS_TOPIC_ARN}" \
  --query "Subscriptions[?Endpoint=='${ALERT_EMAIL}'].SubscriptionArn" \
  --output text)"

if [[ -n "${EXISTING_SUB}" ]]; then
  echo "[SKIP] Email '${ALERT_EMAIL}' is already subscribed (${EXISTING_SUB})."
else
  aws sns subscribe \
    --region "${AWS_REGION}" \
    --topic-arn "${SNS_TOPIC_ARN}" \
    --protocol email \
    --notification-endpoint "${ALERT_EMAIL}" >/dev/null
  echo "[OK] Subscribed '${ALERT_EMAIL}' to ${SNS_TOPIC_ARN}."
  echo "[ACTION REQUIRED] Open ${ALERT_EMAIL} inbox and click 'Confirm subscription' from AWS Notifications!"
fi

echo ""
echo "=== Phase 1 Foundation Ready ==="
echo "S3 Bucket : s3://${S3_BUCKET}"
echo "DynamoDB  : ${DDB_TABLE_NAME} (${DDB_TABLE_ARN})"
echo "SNS Topic : ${SNS_TOPIC_ARN}"
echo "LabRole   : ${LAB_ROLE_ARN}"
echo "Next step : Run ./scripts/test.sh to verify resources and tags."
