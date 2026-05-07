#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

"${ROOT_DIR}/config-apply-local.sh"
"${ROOT_DIR}/compose.sh" build openclaw-gateway
"${ROOT_DIR}/compose.sh" up -d openclaw-gateway
