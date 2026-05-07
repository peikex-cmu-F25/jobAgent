#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STATE_DIR="${ROOT_DIR}/state"
BASE_CONFIG="${OPENCLAW_BASE_CONFIG:-${ROOT_DIR}/openclaw.json}"
TARGET_CONFIG="${STATE_DIR}/openclaw.json"

if [ ! -f "${ROOT_DIR}/.env" ]; then
  echo "Missing ${ROOT_DIR}/.env. Copy .env.example to .env first."
  exit 1
fi

if [ ! -f "${BASE_CONFIG}" ]; then
  echo "Missing base config: ${BASE_CONFIG}" >&2
  exit 1
fi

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

mkdir -p "${STATE_DIR}"
cp "${BASE_CONFIG}" "${TARGET_CONFIG}"

replace_token() {
  token=$1
  value=$2
  escaped_value=$(printf '%s' "${value}" | sed 's/[&|]/\\&/g')
  tmp_file=$(mktemp)
  sed "s|${token}|${escaped_value}|g" "${TARGET_CONFIG}" > "${tmp_file}"
  mv "${tmp_file}" "${TARGET_CONFIG}"
}

replace_token "__JOBAGENT_VENDOR_OPENCLAW__" "$(read_env_value "OPENCLAW_REPO")"
replace_token "__JOBAGENT_WORKSPACE_SHARED__" "${ROOT_DIR}/workspace/shared"
replace_token "__JOBAGENT_WORKSPACE_APPROVAL__" "${ROOT_DIR}/workspace/approval"
replace_token "__JOBAGENT_WORKSPACE_SCOUT__" "${ROOT_DIR}/workspace/scout"
replace_token "__JOBAGENT_WORKSPACE_SCORER__" "${ROOT_DIR}/workspace/scorer"
replace_token "__JOBAGENT_WORKSPACE_WRITER__" "${ROOT_DIR}/workspace/writer"
replace_token "__JOBAGENT_WORKSPACE_FILLER__" "${ROOT_DIR}/workspace/filler"
replace_token "__JOBAGENT_WORKSPACE_LOCAL_SMOKE__" "${ROOT_DIR}/workspace/local-smoke"

TELEGRAM_BOT_TOKEN_VALUE=$(read_env_value "TELEGRAM_BOT_TOKEN")
TELEGRAM_OWNER_ID_VALUE=$(read_env_value "TELEGRAM_OWNER_ID")

if [ -n "${TELEGRAM_BOT_TOKEN_VALUE}" ] && [ -n "${TELEGRAM_OWNER_ID_VALUE}" ]; then
  tmp_patch="${STATE_DIR}/.telegram.patch.json"
  cat > "${tmp_patch}" <<EOF
{
  "commands": {
    "ownerAllowFrom": ["telegram:${TELEGRAM_OWNER_ID_VALUE}"]
  },
  "channels": {
    "telegram": {
      "enabled": true,
      "botToken": {
        "source": "env",
        "provider": "default",
        "id": "TELEGRAM_BOT_TOKEN"
      },
      "dmPolicy": "allowlist",
      "allowFrom": ["${TELEGRAM_OWNER_ID_VALUE}"],
      "execApprovals": {
        "enabled": "auto",
        "approvers": ["${TELEGRAM_OWNER_ID_VALUE}"],
        "agentFilter": ["approval"],
        "target": "dm"
      }
    }
  }
}
EOF
  jq -s '.[0] * .[1]' "${TARGET_CONFIG}" "${tmp_patch}" > "${TARGET_CONFIG}.tmp"
  mv "${TARGET_CONFIG}.tmp" "${TARGET_CONFIG}"
  rm -f "${tmp_patch}"
fi

echo "Wrote ${TARGET_CONFIG}"
