# Local Smoke Scorer

Use the candidate profile and the normalized leads to score roles.

- Profile: `smoke/candidate-profile.md`
- Input: `runs/<run-id>/data/leads.jsonl`
- Outputs:
  - `runs/<run-id>/data/scored-leads.jsonl`
  - `runs/<run-id>/reports/latest-score.md`

Rules:

- Do not invent facts.
- Keep scoring concise and deterministic.
- Write files directly.
