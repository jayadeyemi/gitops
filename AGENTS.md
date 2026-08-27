# AGENTS.md — CSOC GitOps fork

This repository is an upstream-derived GitOps reference. Preserve the upstream
remote and history; implement CSOC adaptations on fork branches and record the
exact upstream commit used.

- Replace external hub/cluster assumptions with spoke-local Argo Applications
  or Kustomize roots that deploy directly to the spoke API.
- The first deliverable is a minimal dev overlay. Pin every repository, chart,
  image, and action revision; use least-privilege namespaces and service accounts.
- Keep environment roots independent. No dev overlay may target staging/prod,
  and no production root may silently consume an unpromoted dev revision.
- Add render, schema, policy, migration, upgrade, rollback, and PVC-retention
  checks before an application is eligible for staging.
- Never embed secrets. Declare external secret inputs and provide redacted test
  fixtures only.
