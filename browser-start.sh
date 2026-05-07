#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

"${ROOT_DIR}/compose.sh" run --rm openclaw-cli browser --browser-profile openclaw start
"${ROOT_DIR}/compose.sh" run --rm openclaw-cli browser --browser-profile openclaw status
