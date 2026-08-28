# CSOC adaptation rules

- Keep upstream history and make CSOC changes on a fork branch with an exact
  upstream commit recorded at promotion.
- Central CSOC Argo owns Applications and AppProjects; do not install Argo,
  KRO, CAPI, or CAPO into a spoke through this repository.
- Use distinct application, platform, and monitoring destination identities.
  No credential may use wildcard API groups, resources, or destinations.
- Pin charts, images, and config revisions. Registry cache is render-only in
  the first staging rollout; GPU/MIG, CephFS, S3, Binder, and Outpost fail closed.
