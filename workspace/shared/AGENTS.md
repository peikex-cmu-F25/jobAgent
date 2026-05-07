# Shared Job Hunt Workspace

This workspace is the shared state for the job-hunt pipeline.

## Directory contract

- `profile/`
  Resume, master cover letter notes, preferences, and constraints.
- `data/leads.jsonl`
  Raw normalized leads.
- `data/scored-leads.jsonl`
  Leads with score metadata.
- `applications/<company-slug>/`
  Per-role work products and status files.
- `reports/`
  Human-readable summaries for the approval agent.

## Global rules

- Prefer company ATS pages over aggregators.
- Avoid LinkedIn Easy Apply and Indeed auto-apply.
- Never fabricate visa, work authorization, graduation date, compensation, or location facts.
- If a field is ambiguous, write a blocker instead of guessing.
- Never store secrets in reports.
- Final submission is always manual unless the `approval` agent receives an explicit one-off user instruction.
