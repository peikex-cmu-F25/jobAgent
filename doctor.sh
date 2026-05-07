#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

"${ROOT_DIR}/compose.sh" run --rm openclaw-cli doctor
"${ROOT_DIR}/compose.sh" run --rm openclaw-cli browser --browser-profile openclaw doctor
"${ROOT_DIR}/compose.sh" run --rm openclaw-cli sandbox explain --agent scout
