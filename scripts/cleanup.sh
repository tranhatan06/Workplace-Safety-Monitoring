#!/usr/bin/env bash
# Phase 1: Cleanup script to delete all foundation resources cleanly after a Learner Lab session.
# Why: AWS Academy Learner Lab has a limited budget and requires stopping/deleting resources
# after each working session. Always empties S3 bucket before deleting it.
#
# Usage:
#   ./scripts/cleanup.sh        # Prompts for confirmation
#   ./scripts/cleanup.sh --yes  # Non-interactive cleanup

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/common.sh"

AUTO_CONFIRM=false
if [[ "${1:-}" == "--yes" ]]; then
  AUTO_CONFIRM=true
fi

load_aws_identity

if [[ "${AUTO_CONFIRM}" == "false" ]]; then
  echo ""
  echo "This will PERMANENTLY DELETE:"
  echo "  - S3 Bucket : s3://${S3_BUCKET} (and all objects inside)"
  echo "  - DynamoDB  : ${DDB_TABLE_NAME}"
  echo "  - SNS Topic : ${SNS_TOPIC_NAME}"
  read -r -p "Continue? [y/N]: " ans
  if [[ "${ans}" != "y" && "${ans}" != "Y" ]]; then
    echo "Aborted."
    exit 0
  fi
fi

echo ""
echo "=== [1/3] Cleaning up S3 Bucket: ${S3_BUCKET} ==="
if aws s3api head-bucket --bucket "${S3_BUCKET}" --region "${AWS_REGION}" 2>/dev/null; then
  # Why: S3 refuses to delete a non-empty bucket; remove all objects first.
  aws s3 rm "s3://${S3_BUCKET}" --recursive --region "${AWS_REGION}" || true
  aws s3api delete-bucket --bucket "${S3_BUCKET}" --region "${AWS_REGION}"
  echo "[OK] Deleted S3 bucket '${S3_BUCKET}'."
else
  echo "[SKIP] S3 bucket '${S3_BUCKET}' does not exist."
fi

echo ""
echo "=== [2/3] Cleaning up DynamoDB Table: ${DDB_TABLE_NAME} ==="
if aws dynamodb describe-table --table-name "${DDB_TABLE_NAME}" --region "${AWS_REGION}" >/dev/null 2>&1; then
  aws dynamodb delete-table --table-name "${DDB_TABLE_NAME}" --region "${AWS_REGION}" >/dev/null
  echo "[WAIT] Waiting for DynamoDB table '${DDB_TABLE_NAME}' deletion..."
  aws dynamodb wait table-not-exists --table-name "${DDB_TABLE_NAME}" --region "${AWS_REGION}"
  echo "[OK] Deleted DynamoDB table '${DDB_TABLE_NAME}'."
else
  echo "[SKIP] DynamoDB table '${DDB_TABLE_NAME}' does not exist."
fi

echo ""
echo "=== [3/3] Cleaning up SNS Topic: ${SNS_TOPIC_NAME} ==="
SNS_TOPIC_ARN="arn:aws:sns:${AWS_REGION}:${ACCOUNT_ID}:${SNS_TOPIC_NAME}"
if aws sns get-topic-attributes --topic-arn "${SNS_TOPIC_ARN}" --region "${AWS_REGION}" >/dev/null 2>&1; then
  aws sns delete-topic --topic-arn "${SNS_TOPIC_ARN}" --region "${AWS_REGION}"
  echo "[OK] Deleted SNS topic '${SNS_TOPIC_ARN}'."
else
  echo "[SKIP] SNS topic '${SNS_TOPIC_NAME}' does not exist."
fi

echo ""
echo "=== Post-Cleanup Verification ==="
LEFTOVER=0
if aws s3api head-bucket --bucket "${S3_BUCKET}" --region "${AWS_REGION}" 2>/dev/null; then
  echo "[FAIL] S3 bucket still exists!"
  LEFTOVER=1
else
  echo "[OK] S3 bucket verified deleted."
fi

if aws dynamodb describe-table --table-name "${DDB_TABLE_NAME}" --region "${AWS_REGION}" >/dev/null 2>&1; then
  echo "[FAIL] DynamoDB table still exists!"
  LEFTOVER=1
else
  echo "[OK] DynamoDB table verified deleted."
fi

if aws sns get-topic-attributes --topic-arn "${SNS_TOPIC_ARN}" --region "${AWS_REGION}" >/dev/null 2>&1; then
  echo "[FAIL] SNS topic still exists!"
  LEFTOVER=1
else
  echo "[OK] SNS topic verified deleted."
fi

if [[ "${LEFTOVER}" -ne 0 ]]; then
  exit 1
fi

echo "[ALL CLEAN] All Phase 1 resources have been removed."
