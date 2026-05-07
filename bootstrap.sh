#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STATE_DIR="${ROOT_DIR}/state"
CONFIG_TARGET="${STATE_DIR}/openclaw.json"

mkdir -p "${STATE_DIR}" \
  "${ROOT_DIR}/workspace/shared/bin" \
  "${ROOT_DIR}/workspace/shared/data" \
  "${ROOT_DIR}/workspace/shared/reports" \
  "${ROOT_DIR}/workspace/shared/applications" \
  "${ROOT_DIR}/workspace/shared/profile"

cp "${ROOT_DIR}/openclaw.json" "${CONFIG_TARGET}"

if [ ! -f "${ROOT_DIR}/workspace/shared/profile/resume.md" ]; then
  cat > "${ROOT_DIR}/workspace/shared/profile/resume.md" <<'EOF'
# Resume

Fill this with your current resume.
EOF
fi

if [ ! -f "${ROOT_DIR}/workspace/shared/profile/preferences.md" ]; then
  cat > "${ROOT_DIR}/workspace/shared/profile/preferences.md" <<'EOF'
# Preferences

- Intern and new-grad full-time roles
- US roles
- Company ATS preferred
EOF
fi

if [ ! -f "${ROOT_DIR}/workspace/shared/profile/constraints.md" ]; then
  cat > "${ROOT_DIR}/workspace/shared/profile/constraints.md" <<'EOF'
# Constraints

- Do not guess facts.
- Stop on ambiguous legal or work-auth fields.
EOF
fi

if [ ! -f "${ROOT_DIR}/workspace/shared/profile/work-auth.md" ]; then
  cat > "${ROOT_DIR}/workspace/shared/profile/work-auth.md" <<'EOF'
# Work Auth

Fill in your work authorization, location, and visa constraints here.
EOF
fi

echo "Wrote ${CONFIG_TARGET}"
echo "Next steps:"
echo "  1. Copy ${ROOT_DIR}/.env.example to ${ROOT_DIR}/.env and fill secrets"
echo "  2. Fill profile files under ${ROOT_DIR}/workspace/shared/profile"
echo "  3. Run ${ROOT_DIR}/compose.sh build openclaw-gateway"
echo "  4. Run ${ROOT_DIR}/start.sh"
