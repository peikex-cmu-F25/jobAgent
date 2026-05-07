#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SHARED_ROOT="${ROOT_DIR}/workspace/shared"

read_env_value() {
  key=$1
  awk -F= -v key="$key" '
    $1 == key {
      sub(/^[^=]*=/, "", $0)
      print
      exit
    }
  ' "${ROOT_DIR}/.env"
}

run_cron_json() {
  "${ROOT_DIR}/compose.sh" run --rm openclaw-cli cron list --json 2>/dev/null | sed -n '/^[[:space:]]*[{[]/,$p'
}

remove_existing_job() {
  job_name=$1
  existing_ids=$(run_cron_json | jq -r --arg name "${job_name}" '.jobs[]? | select(.name == $name) | .id')
  if [ -z "${existing_ids}" ]; then
    return 0
  fi
  for job_id in ${existing_ids}; do
    "${ROOT_DIR}/compose.sh" run --rm openclaw-cli cron rm "${job_id}" >/dev/null
  done
}

run_cron_add() {
  if [ -n "${TELEGRAM_DELIVERY_TARGET_VALUE:-}" ]; then
    "${ROOT_DIR}/compose.sh" run --rm openclaw-cli cron add "$@" \
      --announce \
      --channel telegram \
      --to "${TELEGRAM_DELIVERY_TARGET_VALUE}"
  else
    "${ROOT_DIR}/compose.sh" run --rm openclaw-cli cron add "$@" --no-deliver
  fi
}

if [ -f "${ROOT_DIR}/.env" ]; then
  TELEGRAM_DELIVERY_TARGET_VALUE=$(read_env_value "TELEGRAM_DELIVERY_TARGET")
fi

remove_existing_job "job-scout-every-3h"
run_cron_add \
  --name "job-scout-every-3h" \
  --cron "15 */3 * * *" \
  --tz "America/Los_Angeles" \
  --session isolated \
  --agent scout \
  --message "Read your workspace instructions. Search for newly opened US software intern and new-grad full-time roles from the last 72 hours. Prioritize company ATS pages. Normalize and dedupe leads. Save them into ${SHARED_ROOT}/data/leads.jsonl and write a short summary to ${SHARED_ROOT}/reports/latest-scout.md. Do not submit or start any application."

remove_existing_job "job-score-every-3h"
run_cron_add \
  --name "job-score-every-3h" \
  --cron "35 */3 * * *" \
  --tz "America/Los_Angeles" \
  --session isolated \
  --agent scorer \
  --message "Read ${SHARED_ROOT}/data/leads.jsonl and my profile materials. Score all unapplied roles by fit, location, level, visa friction, and recency. Write ranked results to ${SHARED_ROOT}/data/scored-leads.jsonl and a concise report to ${SHARED_ROOT}/reports/latest-score.md."

remove_existing_job "job-write-every-4h"
run_cron_add \
  --name "job-write-every-4h" \
  --cron "5 */4 * * *" \
  --tz "America/Los_Angeles" \
  --session isolated \
  --agent writer \
  --message "Read the highest-ranked unapplied roles from ${SHARED_ROOT}/data/scored-leads.jsonl. For the best 3 roles, prepare tailored resume bullets, cover letter draft, recruiter summary, and likely ATS answers under ${SHARED_ROOT}/applications/<company-slug>/materials/. Do not submit any application."

remove_existing_job "job-prefill-every-6h"
run_cron_add \
  --name "job-prefill-every-6h" \
  --cron "25 */6 * * *" \
  --tz "America/Los_Angeles" \
  --session isolated \
  --agent filler \
  --message "Read prepared application materials from ${SHARED_ROOT}/applications/. Open company ATS flows for the highest-priority prepared roles. Prefill all fields you can confidently answer, stop before the final submit step, and save a status file under each application directory named prefill-status.md. If a site blocks automation, requires captcha, 2FA, or ambiguous legal answers, stop and record a blocker. Never click final submit."

remove_existing_job "job-approval-brief-twice-daily"
run_cron_add \
  --name "job-approval-brief-twice-daily" \
  --cron "0 9,18 * * *" \
  --tz "America/Los_Angeles" \
  --session isolated \
  --agent approval \
  --message "Read all reports and application status files under ${SHARED_ROOT}/. Summarize which roles are ready for manual approval and which are blocked. Group them into ready, needs edits, blocked, expired, and duplicate. Do not submit anything. Tell me exactly which company directories are ready for me to review."
