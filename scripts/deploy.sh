#!/usr/bin/env bash
# Phase 1: Entrypoint deployment wrapper.
# Runs the Learner Lab limit check (optional) and provisions foundation resources.
# This script will be extended in Phases 2 and 3 to deploy Lambda, API Gateway, and Dashboard.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

SKIP_CHECK=false
if [[ "${1:-}" == "--skip-check" ]]; then
  SKIP_CHECK=true
fi

if [[ "${SKIP_CHECK}" == "false" ]]; then
  "${REPO_ROOT}/scripts/check_lab_limits.sh"
fi

"${REPO_ROOT}/infra/init_foundation.sh"
