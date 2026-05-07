# OpenClaw job hunt deployment

This repository is a runnable deployment wrapper around a separate local clone
of the official OpenClaw repo.

It is designed for:

- Dockerized OpenClaw gateway
- native Codex runtime for the job pipeline agents
- Docker sandbox for unattended non-main sessions
- sandboxed browser automation for search and form prefill
- explicit human approval before any final submission

## Agent layout

- `approval`
  Main operator-facing agent. Runs on host. Reviews outputs and is the only
  agent allowed to perform final application submission.
- `scout`
  Finds new intern and full-time roles, normalizes leads, dedupes URLs, and
  stores them.
- `scorer`
  Scores leads against your profile and filters to high-fit roles.
- `writer`
  Produces tailored resume bullets, cover letters, and ATS answers.
- `filler`
  Opens company ATS flows and prefills up to the last confirmation step.

All unattended work is pinned to `scout`, `scorer`, `writer`, or `filler`.
Those agents run in non-main sandboxed sessions by default.

## What this does not do

This stack intentionally does not blind-submit applications.

- The cron jobs stop at `ready-for-submit`.
- `approval` is the only agent with instructions that permit final submission.
- Final submission still requires a specific human instruction.
- LinkedIn/Indeed auto-apply flows are intentionally out of scope.

## Files

- `openclaw.json`
  Base config that can run locally without any chat channel enabled.
- `openclaw.telegram.json.example`
  Optional Telegram patch. Replace the placeholder user ID with your real one
  before merging it into `state/openclaw.json`.
- `.env.example`
  Environment template for Docker and provider/channel secrets.
- `docker-compose.override.yml`
  Host-path parity mounts plus Docker socket wiring for sandboxing.
- `compose.sh`
  Canonical wrapper for `docker compose` so the right repo, env file, and
  override file are always used together.
- `config-apply.sh`
  Rebuilds `state/openclaw.json` from the base config and optionally enables
  Telegram from `.env`.
- `config-apply-local.sh`
  Switches the deployment to the local `Ollama/Llama` smoke-test profile.
- `bootstrap.sh`
  Seeds `state/openclaw.json` and required workspace directories.
- `doctor.sh`
  Runs the three highest-signal post-start checks.
- `browser-start.sh`
  Starts the managed `openclaw` browser profile and prints its status. Useful
  after gateway recreates or browser image changes.
- `start.sh`
  Applies config and starts the gateway in one step.
- `start-local.sh`
  Applies the local `Ollama/Llama` config and starts the gateway without the
  Codex/OpenAI path.
- `install-cron.sh`
  Installs the recurring job pipeline. The script is idempotent and replaces
  existing jobs with the same names. Telegram announcements are optional.
- `preflight.sh`
  Checks the four common failure points before unattended runs:
  model availability, auth profiles, browser status, and cron registration.
- `preflight-local.sh`
  Checks that the Dockerized gateway can see the host Ollama daemon and the
  `llama3.2` smoke-test model.
- `local-smoke.sh`
  Runs an offline `scout -> scorer -> writer -> filler -> approval` pass using
  a synthetic sample dataset and a synthetic candidate profile.
- `workspace/`
  Shared job-hunt workspace plus per-agent persona files.

## First run

1. Copy `.env.example` to `.env`.
2. Fill at least:
   - `OPENAI_API_KEY` or Codex auth path you intend to use
   - `OPENCLAW_GATEWAY_TOKEN`
   - `OPENCLAW_REPO` pointing at your local OpenClaw clone
   - `OPENCLAW_CONFIG_DIR` pointing at this repo's `state/` directory
   - `OPENCLAW_WORKSPACE_DIR` pointing at this repo's `workspace/` directory
   - `OPENCLAW_DOCKER_SOCKET` if your Docker socket is not `/var/run/docker.sock`
3. Run:

   ```sh
   ./bootstrap.sh
   ```

4. Apply config:

   ```sh
   ./config-apply.sh
   ```

5. Build the image:

   ```sh
   ./compose.sh build openclaw-gateway
   ```

6. Start the gateway:

   ```sh
   ./start.sh
   ```

7. Authenticate the OpenAI provider used by the configured models. The simplest
   path is setting `OPENAI_API_KEY` in `.env`. If you prefer provider auth
   profiles, run:

   ```sh
   ./compose.sh run --rm openclaw-cli models auth login --provider openai
   ```

   Then verify availability:

   ```sh
   ./compose.sh run --rm openclaw-cli models list --json
   ```

   Your configured `openai/*` models should report `"available": true`.

8. Run validation:

   ```sh
   ./preflight.sh
   ./browser-start.sh
   ./doctor.sh
   ```

9. Install cron jobs:

   ```sh
   ./install-cron.sh
   ```

10. Optional smoke test:

   ```sh
   ./compose.sh run --rm openclaw-cli cron list --json
   ./compose.sh run --rm openclaw-cli cron run <scout-job-id> --expect-final --timeout 120000
   ```

   If that fails with `401 Unauthorized`, your model auth is still missing.

## Local Ollama smoke test

Use this path when you want to validate the workflow shape without any OpenAI
or Codex auth.

1. Pull a lightweight local Llama model on the host:

   ```sh
   ollama pull llama3.2
   ```

2. Switch the deployment to the local test config:

   ```sh
   ./config-apply-local.sh
   ./start-local.sh
   ```

3. Validate the local model path:

   ```sh
   ./preflight-local.sh
   ```

4. Run the offline smoke flow:

   ```sh
   ./local-smoke.sh
   ```

The smoke path writes sample outputs under
`workspace/local-smoke/runs/<run-id>/` using the fixtures in
`workspace/local-smoke/smoke/`.

## Optional Telegram approval path

The base config leaves Telegram disabled so you can verify the stack first.

If you want Telegram:

1. Set `TELEGRAM_BOT_TOKEN` and `TELEGRAM_OWNER_ID` in `.env`.
2. Re-run:

   ```sh
   ./config-apply.sh
   ```

3. If you want cron summaries pushed to Telegram, also set
   `TELEGRAM_DELIVERY_TARGET`.

## Notes

- This repo does not vendor OpenClaw itself; keep `OPENCLAW_REPO` pointed at a
  separate clone.
- Runtime state, auth, and generated job artifacts are intentionally gitignored.
- The local Ollama smoke flow is useful for wiring checks, but a lightweight
  local model may still produce poor application artifacts.

## What still needs live verification

- OpenAI model auth must be completed inside OpenClaw or via `OPENAI_API_KEY`.
- Browser-driven ATS flows depend on the specific sites you target.
- Real job runs still depend on filling the profile files under
  `workspace/shared/profile/`.
