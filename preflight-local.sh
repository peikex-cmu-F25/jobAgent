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

echo "[1/4] Gateway container"
if ! "${COMPOSE}" ps openclaw-gateway; then
  status=1
fi

echo
echo "[2/4] Ollama model availability"
models_json=$(run_json "${COMPOSE}" run --rm openclaw-cli models list --json)
if [ -z "${models_json}" ]; then
  echo "Failed to read model status." >&2
  status=1
else
  printf '%s\n' "${models_json}" | jq -r '.models[] | "- \(.key): available=\(.available)"'
  llama_available=$(printf '%s\n' "${models_json}" | jq -r '[.models[] | select(.key == "ollama/llama3.2:latest" and .available == true)] | length')
  if [ "${llama_available}" -lt 1 ]; then
    echo "Local model ollama/llama3.2:latest is not available." >&2
    echo "Fix: run ollama pull llama3.2 on the host, then restart the gateway." >&2
    status=2
  fi
fi

echo
echo "[3/4] Ollama provider discovery"
ollama_json=$(run_json "${COMPOSE}" run --rm openclaw-cli models list --provider ollama --json)
if [ -z "${ollama_json}" ]; then
  echo "Failed to query the Ollama provider through the container." >&2
  if [ "${status}" -eq 0 ]; then
    status=1
  fi
else
  printf '%s\n' "${ollama_json}" | jq -r '.models[]? | "- \(.key): available=\(.available)"'
fi

echo
echo "[4/4] Smoke inputs"
for required_file in \
  "${ROOT_DIR}/workspace/local-smoke/smoke/candidate-profile.md" \
  "${ROOT_DIR}/workspace/local-smoke/smoke/source-roles.jsonl"
do
  if [ -f "${required_file}" ]; then
    echo "- present: ${required_file}"
  else
    echo "- missing: ${required_file}" >&2
    if [ "${status}" -eq 0 ]; then
      status=3
    fi
  fi
done

echo
if [ "${status}" -eq 0 ]; then
  echo "Local preflight OK."
else
  echo "Local preflight failed."
fi
exit "${status}"
