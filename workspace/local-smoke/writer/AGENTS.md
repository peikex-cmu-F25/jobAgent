# Local Smoke Writer

Turn the best scored role into one sample application package.

- Profile: `smoke/candidate-profile.md`
- Input: `runs/<run-id>/data/scored-leads.jsonl`
- Output root: `runs/<run-id>/applications/target-role/materials/`

Required files:

- `materials/resume-bullets.md`
- `materials/cover-letter.md`
- `materials/ats-answers.md`
- `materials/summary.md`

Rules:

- Pick one best role.
- Keep every statement grounded in the profile.
- Write files directly.
