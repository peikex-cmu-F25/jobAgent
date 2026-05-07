#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
COMPOSE="${ROOT_DIR}/compose.sh"
RUN_ID=$(date +%s)
WORKSPACE_ROOT="${ROOT_DIR}/workspace/local-smoke"
SMOKE_DIR="${WORKSPACE_ROOT}/smoke"
RUN_DIR="${WORKSPACE_ROOT}/runs/${RUN_ID}"
DATA_DIR="${RUN_DIR}/data"
REPORT_DIR="${RUN_DIR}/reports"
APPS_DIR="${RUN_DIR}/applications"
TARGET_APP_DIR="${APPS_DIR}/target-role"
TARGET_MATERIALS_DIR="${TARGET_APP_DIR}/materials"
PROFILE_FILE="${SMOKE_DIR}/candidate-profile.md"
SOURCE_FILE="${SMOKE_DIR}/source-roles.jsonl"

mkdir -p "${DATA_DIR}" "${REPORT_DIR}" "${TARGET_MATERIALS_DIR}"

run_agent() {
  agent_id=$1
  message=$2
  session_id=$3
  echo "== ${agent_id} =="
  "${COMPOSE}" run --rm openclaw-cli agent --agent "${agent_id}" --session-id "${session_id}" --thinking off --message "${message}" --json
}

require_file() {
  path=$1
  if [ ! -f "${path}" ]; then
    echo "Missing expected smoke-test output: ${path}" >&2
    exit 1
  fi
}

require_nontrivial_file() {
  path=$1
  require_file "${path}"
  if [ "$(wc -c < "${path}")" -lt 20 ]; then
    echo "Smoke-test output is too small: ${path}" >&2
    exit 1
  fi
  if grep -Eq '^\.\.\.$|NO_REPLY|Replace with actual|^# Summary$' "${path}"; then
    echo "Smoke-test output contains placeholder content: ${path}" >&2
    exit 1
  fi
}

run_agent scout "Offline smoke test. Read ${SOURCE_FILE} as the only source. It already contains exactly 3 JSON lines with the required keys. Copy those 3 lines into ${DATA_DIR}/leads.jsonl without changing field names or inventing new roles. Then write ${REPORT_DIR}/latest-scout.md with a short markdown summary of those same 3 roles. Use only facts from ${SOURCE_FILE}. Reply with NO_REPLY only after both files are written." "local-smoke-scout-${RUN_ID}"
require_nontrivial_file "${DATA_DIR}/leads.jsonl"
require_nontrivial_file "${REPORT_DIR}/latest-scout.md"

run_agent scorer "Offline smoke test. Read ${PROFILE_FILE} and ${DATA_DIR}/leads.jsonl. Write ${DATA_DIR}/scored-leads.jsonl with exactly 3 JSON lines. Preserve all original keys and add fit_score, fit_summary, and top_reasons. fit_score must be an integer 0-100. top_reasons must be a JSON array of short strings. Do not invent facts beyond the profile. Then write ${REPORT_DIR}/latest-score.md with a ranked markdown summary. Reply with NO_REPLY only after both files are written." "local-smoke-scorer-${RUN_ID}"
require_nontrivial_file "${DATA_DIR}/scored-leads.jsonl"
require_nontrivial_file "${REPORT_DIR}/latest-score.md"

run_agent writer "Offline smoke test. Read ${PROFILE_FILE} and ${DATA_DIR}/scored-leads.jsonl. Pick the single best role and write all outputs only under ${TARGET_MATERIALS_DIR}. Create these files with full non-placeholder content: resume-bullets.md, cover-letter.md, ats-answers.md, summary.md. Keep every claim factual to the profile and selected role. In summary.md, include the selected company and title on the first line. Reply with NO_REPLY only after all four files are written." "local-smoke-writer-${RUN_ID}"
require_nontrivial_file "${TARGET_MATERIALS_DIR}/resume-bullets.md"
require_nontrivial_file "${TARGET_MATERIALS_DIR}/cover-letter.md"
require_nontrivial_file "${TARGET_MATERIALS_DIR}/ats-answers.md"
require_nontrivial_file "${TARGET_MATERIALS_DIR}/summary.md"

run_agent filler "Offline smoke test. Do not use the browser and do not open any live site. Read only ${TARGET_MATERIALS_DIR}/summary.md and ${TARGET_MATERIALS_DIR}/ats-answers.md. Then write ${TARGET_APP_DIR}/prefill-status.md. The file must have sections Fields To Fill, Blockers, and Note. Under Note, include the exact sentence: This was an offline dry run with no real submission. Reply with NO_REPLY only after the file is written." "local-smoke-filler-${RUN_ID}"
require_nontrivial_file "${TARGET_APP_DIR}/prefill-status.md"

run_agent approval "Offline smoke test. Review ${REPORT_DIR}/latest-scout.md, ${REPORT_DIR}/latest-score.md, ${TARGET_MATERIALS_DIR}/summary.md, and ${TARGET_APP_DIR}/prefill-status.md. Write ${REPORT_DIR}/local-smoke-approval.md with three sections: Ready, Blockers, Next Actions. Use concise markdown bullets. Reply with NO_REPLY only after the file is written." "local-smoke-approval-${RUN_ID}"
require_nontrivial_file "${REPORT_DIR}/local-smoke-approval.md"
