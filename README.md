# GitOps reference fork

This upstream-derived fork records the pinned CSOC v2 source inventory and
delivery boundary. Central Argo creates control objects in the management
cluster and uses purpose-specific credentials to render foundation,
monitoring, storage, and application resources directly into spokes.

The first staging rollout activates foundation, smoke, dummy-auth JupyterHub,
and monitoring only. See `argo/csoc-v2/source-pins.yaml` for exact versions.
