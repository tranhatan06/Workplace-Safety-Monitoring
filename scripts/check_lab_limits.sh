#!/usr/bin/env bash
# Phase 1: Early capability & limit check for AWS Academy Learner Lab.
# Why: Learner Lab restricts some APIs/services via SCPs. Running this probe in
# Week 1 surfaces any restriction immediately so we can apply safe fallbacks.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/common.sh"

load_aws_identity

PASS_COUNT=0
WARN_COUNT=0
FAIL_COUNT=0

check_cmd() {
  local label="$1"
  local severity="$2" # required | optional
  shift 2

  echo -n "[CHECK] ${label} ... "
  local output
  if output="$("$@" 2>&1)"; then
    echo "PASS"
    PASS_COUNT=$((PASS_COUNT + 1))
    return 0
  else
    if [[ "${severity}" == "optional" ]]; then
      echo "WARN (restricted or unavailable)"
      echo "        Detail: $(echo "${output}" | head -n 2 | tr '\n' ' ')"
      WARN_COUNT=$((WARN_COUNT + 1))
      return 0
    else
      echo "FAIL"
      echo "        Detail: $(echo "${output}" | head -n 3 | tr '\n' ' ')"
      FAIL_COUNT=$((FAIL_COUNT + 1))
      return 1
    fi
  fi
}

echo ""
echo "--- Checking required services for Workplace Safety Monitoring ---"

# 1. Verify LabRole exists (read-only; NEVER create IAM roles/users).
# Note: Some Learner Lab setups block iam:GetRole while still allowing iam:PassRole to Lambda.
check_cmd "IAM LabRole lookup (read-only)" optional \
  aws iam get-role --role-name "${LAB_ROLE_NAME}" --query 'Role.Arn' --output text

# 2. Core AI/ML API: Amazon Rekognition DetectProtectiveEquipment
# Uses a tiny 160x120 probe JPEG in data/probe/probe_blank.jpg (~1 API call, ~$0.001).
PROBE_IMG="${REPO_ROOT}/data/probe/probe_blank.jpg"
if [[ ! -f "${PROBE_IMG}" ]]; then
  echo "[ERROR] Missing probe image: ${PROBE_IMG}" >&2
  exit 1
fi
check_cmd "Rekognition DetectProtectiveEquipment" required \
  aws rekognition detect-protective-equipment \
    --region "${AWS_REGION}" \
    --image-bytes "fileb://${PROBE_IMG}" \
    --summarization-attributes '{"MinConfidence":80,"RequiredEquipmentTypes":["FACE_COVER","HAND_COVER","HEAD_COVER"]}' \
    --query 'ProtectiveEquipmentModelVersion' \
    --output text || true

# 3. Storage & Database
check_cmd "S3 ListBuckets" required \
  aws s3api list-buckets --region "${AWS_REGION}" --query 'Owner.ID' --output text || true

check_cmd "DynamoDB ListTables" required \
  aws dynamodb list-tables --region "${AWS_REGION}" --query 'TableNames' --output text || true

# 4. Notifications & Compute
check_cmd "SNS ListTopics" required \
  aws sns list-topics --region "${AWS_REGION}" --query 'Topics' --output text || true

check_cmd "Lambda ListFunctions" required \
  aws lambda list-functions --region "${AWS_REGION}" --query 'Functions[].FunctionName' --output text || true

# 5. API Gateway (check both HTTP API v2 and REST API v1 to choose the best supported one)
check_cmd "API Gateway v2 (HTTP API)" optional \
  aws apigatewayv2 get-apis --region "${AWS_REGION}" --query 'Items[].Name' --output text

check_cmd "API Gateway v1 (REST API)" optional \
  aws apigateway get-rest-apis --region "${AWS_REGION}" --query 'items[].name' --output text

# 6. Scheduling for Camera Simulator (EventBridge Rules vs EventBridge Scheduler)
check_cmd "EventBridge Rules (events list-rules)" optional \
  aws events list-rules --region "${AWS_REGION}" --query 'Rules[].Name' --output text

check_cmd "EventBridge Scheduler (scheduler list-schedules)" optional \
  aws scheduler list-schedules --region "${AWS_REGION}" --query 'Schedules[].Name' --output text

# 7. Monitoring
check_cmd "CloudWatch Logs (describe-log-groups)" optional \
  aws logs describe-log-groups --region "${AWS_REGION}" --limit 1 --query 'logGroups[].logGroupName' --output text

echo ""
echo "=== Summary: PASS=${PASS_COUNT}, WARN=${WARN_COUNT}, FAIL=${FAIL_COUNT} ==="
if [[ "${WARN_COUNT}" -gt 0 ]]; then
  echo "[NOTE] If EventBridge Scheduler shows WARN, we will use EventBridge Rules or a local simulator script."
  echo "       If API Gateway v2 shows WARN, we will use API Gateway v1 (REST API)."
  echo "       If IAM GetRole shows WARN, LabRole (${LAB_ROLE_ARN}) can still usually be passed to Lambda."
fi

if [[ "${FAIL_COUNT}" -gt 0 ]]; then
  echo "[ACTION REQUIRED] One or more REQUIRED services failed. Share this output before Phase 2." >&2
  exit 1
fi

echo "[OK] All required Learner Lab services are reachable in ${AWS_REGION}."
