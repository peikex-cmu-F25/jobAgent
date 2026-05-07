#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OPENCLAW_BASE_CONFIG="${ROOT_DIR}/openclaw.local-test.json" "${ROOT_DIR}/config-apply.sh"
