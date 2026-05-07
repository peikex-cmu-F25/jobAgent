# Local Smoke Workspace

This workspace exists only to validate the local-model job-hunt flow.

Rules:

- Do not perform onboarding.
- Do not introduce yourself.
- Do not chat about setup.
- Use only `read` and `write`.
- Only write the requested output files.
- Do not browse.
- Do not submit anything.
- Do not invent placeholder content.
- If a prompt names exact files or directories, use only those exact paths.

Directory contract:

- `smoke/`
  Static input fixtures for local testing.
- `runs/<run-id>/data/`
  Generated lead and score files.
- `runs/<run-id>/reports/`
  Generated summaries.
- `runs/<run-id>/applications/`
  Generated application materials and prefill notes.
