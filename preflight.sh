#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
COMPOSE="${ROOT_DIR}/compose.sh"
status=0

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 1
  fi
}

run_json() {
  "$@" 2>/dev/null | sed -n '/^[[:space:]]*[{[]/,$p'
}

need_cmd jq

if [ ! -f "${ROOT_DIR}/.env" ]; then
  echo "Missing ${ROOT_DIR}/.env. Copy .env.example first." >&2
  exit 1
fi

echo "[1/5] Gateway container"
if ! "${COMPOSE}" ps openclaw-gateway; then
  status=1
fi

echo
echo "[2/5] Model availability"
models_json=$(run_json "${COMPOSE}" run --rm openclaw-cli models list --json)
if [ -z "${models_json}" ]; then
  echo "Failed to read model status." >&2
  status=1
else
  printf '%s\n' "${models_json}" | jq -r '.models[] | "- \(.key): available=\(.available)"'
  missing_models=$(printf '%s\n' "${models_json}" | jq -r '[.models[] | select(.available != true) | .key] | join(",")')
  if [ -n "${missing_models}" ]; then
    echo "Model auth is incomplete for: ${missing_models}" >&2
    echo "Fix: set OPENAI_API_KEY in .env or run ./compose.sh run --rm openclaw-cli models auth login --provider openai" >&2
    status=2
  fi
fi

echo
echo "[3/5] Auth profiles"
for agent_id in approval scout; do
  auth_text=$("${COMPOSE}" run --rm openclaw-cli models auth list --agent "${agent_id}" 2>/dev/null || true)
  echo "${auth_text}"
  if printf '%s' "${auth_text}" | grep -q 'Profiles: (none)'; then
    echo "Agent ${agent_id} has no saved auth profiles." >&2
    if [ "${status}" -eq 0 ]; then
      status=2
    fi
  fi
done

echo
echo "[4/5] Browser control"
if ! "${COMPOSE}" run --rm openclaw-cli browser --browser-profile openclaw status; then
  if [ "${status}" -eq 0 ]; then
    status=1
  fi
fi

echo
echo "[5/5] Cron jobs"
cron_json=$(run_json "${COMPOSE}" run --rm openclaw-cli cron list --json)
if [ -z "${cron_json}" ]; then
  echo "Failed to read cron status." >&2
  if [ "${status}" -eq 0 ]; then
    status=1
  fi
else
  printf '%s\n' "${cron_json}" | jq -r '.jobs[] | "- \(.name): \(.agentId) / next=\(.state.nextRunAtMs // 0)"'
  job_count=$(printf '%s\n' "${cron_json}" | jq -r '.total')
  if [ "${job_count}" -lt 5 ]; then
    echo "Expected 5 cron jobs, found ${job_count}." >&2
    status=3
  fi

  delivery_warnings=$(printf '%s\n' "${cron_json}" | jq -r '
    .deliveryPreviews // {}
    | to_entries[]
    | select(.value.detail? | contains("no route"))
    | .value.label + ": " + .value.detail
  ')
  if [ -n "${delivery_warnings}" ]; then
    echo
    echo "Delivery warnings:"
    printf '%s\n' "${delivery_warnings}"
  fi
fi

echo
if [ "${status}" -eq 0 ]; then
  echo "Preflight OK."
else
  echo "Preflight failed."
fi
exit "${status}"
