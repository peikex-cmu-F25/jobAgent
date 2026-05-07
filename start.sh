#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

"${ROOT_DIR}/config-apply.sh"
"${ROOT_DIR}/compose.sh" up -d openclaw-gateway
"${ROOT_DIR}/browser-start.sh"
