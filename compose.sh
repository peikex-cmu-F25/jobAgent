#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ENV_FILE="${ROOT_DIR}/.env"

if [ ! -f "${ENV_FILE}" ]; then
  echo "Missing ${ENV_FILE}. Copy .env.example to .env first."
  exit 1
fi

load_env_exports() {
  while IFS= read -r line || [ -n "${line}" ]; do
    case "${line}" in
      "" | \#*)
        continue
        ;;
    esac
    key=${line%%=*}
    value=${line#*=}
    export "${key}=${value}"
  done < "${ENV_FILE}"
}

load_env_exports

OPENCLAW_REPO=$(awk -F= '/^OPENCLAW_REPO=/{print $2}' "${ENV_FILE}" | tail -n 1)
if [ -z "${OPENCLAW_REPO}" ]; then
  echo "OPENCLAW_REPO is missing in ${ENV_FILE}"
  exit 1
fi

write_env_value() {
  key=$1
  value=$2
  tmp_file=$(mktemp)
  awk -v key="$key" -v value="$value" '
    BEGIN { found = 0 }
    $0 ~ "^" key "=" { print key "=" value; found = 1; next }
    { print }
    END { if (!found) print key "=" value }
  ' "${ENV_FILE}" > "${tmp_file}"
  mv "${tmp_file}" "${ENV_FILE}"
}

OPENCLAW_GATEWAY_TOKEN=$(awk -F= '/^OPENCLAW_GATEWAY_TOKEN=/{sub(/^[^=]*=/, ""); print; exit}' "${ENV_FILE}")
if [ -z "${OPENCLAW_GATEWAY_TOKEN}" ]; then
  if command -v openssl >/dev/null 2>&1; then
    OPENCLAW_GATEWAY_TOKEN=$(openssl rand -hex 32)
  else
    OPENCLAW_GATEWAY_TOKEN=$(python3 - <<'PY'
import secrets
print(secrets.token_hex(32))
PY
)
  fi
  write_env_value "OPENCLAW_GATEWAY_TOKEN" "${OPENCLAW_GATEWAY_TOKEN}"
fi
export OPENCLAW_GATEWAY_TOKEN

DOCKER_SOCKET=$(awk -F= '/^OPENCLAW_DOCKER_SOCKET=/{sub(/^[^=]*=/, ""); print; exit}' "${ENV_FILE}")
if [ -z "${DOCKER_SOCKET}" ]; then
  DOCKER_SOCKET="/var/run/docker.sock"
fi
if [ -S "/var/run/docker.sock" ] && [ "${DOCKER_SOCKET}" != "/var/run/docker.sock" ]; then
  case "${DOCKER_SOCKET}" in
    "$HOME"/.docker/run/docker.sock)
      DOCKER_SOCKET="/var/run/docker.sock"
      ;;
  esac
fi
export OPENCLAW_DOCKER_SOCKET="${DOCKER_SOCKET}"
if [ -S "${DOCKER_SOCKET}" ]; then
  if stat -c '%g' "${DOCKER_SOCKET}" >/dev/null 2>&1; then
    DOCKER_GID=$(stat -c '%g' "${DOCKER_SOCKET}")
  else
    DOCKER_GID=$(stat -f '%g' "${DOCKER_SOCKET}")
  fi
  export DOCKER_GID
  export OPENCLAW_DOCKER_SOCKET="${DOCKER_SOCKET}"
fi

exec docker compose \
  --env-file "${ENV_FILE}" \
  -f "${OPENCLAW_REPO}/docker-compose.yml" \
  -f "${ROOT_DIR}/docker-compose.override.yml" \
  "$@"
