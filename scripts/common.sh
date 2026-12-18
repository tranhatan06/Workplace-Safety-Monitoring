#!/usr/bin/env bash
# Shared configuration loader and AWS Learner Lab safety guards.
# Why: Avoid hardcoding Account IDs, regions, or emails in scripts, and enforce
# hard Learner Lab constraints (only us-east-1/us-west-2, LabRole, required tags).

set -euo pipefail

# Resolve repository root regardless of where the user runs the script from.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Load optional local .env file (gitignored) if present.
if [[ -f "${REPO_ROOT}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${REPO_ROOT}/.env"
  set +a
fi

# Default configuration values (can be overridden by .env or shell env vars).
AWS_REGION="${AWS_REGION:-us-east-1}"
PROJECT_TAG="${PROJECT_TAG:-PPE-Safety-Monitoring}"
OWNER_TAG="${OWNER_TAG:-24110324}"
PROJECT_SLUG="${PROJECT_SLUG:-ppe-safety-monitoring}"
DDB_TABLE_NAME="${DDB_TABLE_NAME:-ppe-violations}"
SNS_TOPIC_NAME="${SNS_TOPIC_NAME:-ppe-safety-alerts}"
LAB_ROLE_NAME="${LAB_ROLE_NAME:-LabRole}"
ALERT_EMAIL="${ALERT_EMAIL:-}"

# Guard 1: Enforce AWS Academy Learner Lab allowed regions.
if [[ "${AWS_REGION}" != "us-east-1" && "${AWS_REGION}" != "us-west-2" ]]; then
  echo "[ERROR] AWS_REGION='${AWS_REGION}' is NOT allowed in AWS Learner Lab." >&2
  echo "        Allowed regions: us-east-1 or us-west-2." >&2
  exit 1
fi

# Guard 2: Verify AWS CLI is installed.
if ! command -v aws >/dev/null 2>&1; then
  echo "[ERROR] AWS CLI ('aws') not found. Please install AWS CLI v2 first." >&2
  exit 1
fi

# Dynamically query AWS Account ID so it is never hardcoded in Git.
load_aws_identity() {
  echo "=== AWS Session Context ==="
  echo "UTC Time : $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
  echo "LocalTime: $(date '+%Y-%m-%d %H:%M:%S %Z')"

  if ! CALLER_IDENTITY="$(aws sts get-caller-identity --region "${AWS_REGION}" --output json 2>&1)"; then
    echo "[ERROR] Unable to authenticate with AWS STS." >&2
    echo "        Paste fresh Learner Lab credentials (AWS Details > AWS CLI > Show) into ~/.aws/credentials." >&2
    echo "        Details: ${CALLER_IDENTITY}" >&2
    exit 1
  fi

  ACCOUNT_ID="$(aws sts get-caller-identity --region "${AWS_REGION}" --query 'Account' --output text)"
  CALLER_ARN="$(aws sts get-caller-identity --region "${AWS_REGION}" --query 'Arn' --output text)"

  # Deterministic, globally unique S3 bucket name without hardcoding Account ID in Git.
  S3_BUCKET="${S3_BUCKET:-${PROJECT_SLUG}-${ACCOUNT_ID}-${AWS_REGION}}"
  LAB_ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${LAB_ROLE_NAME}"

  echo "Account  : ${ACCOUNT_ID}"
  echo "Caller   : ${CALLER_ARN}"
  echo "Region   : ${AWS_REGION}"
  echo "LabRole  : ${LAB_ROLE_ARN}"
  echo "S3 Bucket: ${S3_BUCKET}"
  echo "Tags     : Project=${PROJECT_TAG}, Owner=${OWNER_TAG}"
  echo "==========================="
}
