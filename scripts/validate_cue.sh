#!/usr/bin/env bash
set -euo pipefail

check() {
  local schema="$1"
  local file="$2"

  echo "cue vet ${file} as ${schema}"
  cue vet -c cue/argo.cue -d "${schema}" "${file}"
}

check '#DisabledLegacyRoot' argo/root/app-of-apps.yaml
check '#CommunityRoot' argo/root/community-hub-apps.yaml
check '#Nairr250532Root' argo/root/nairr250532-hub-apps.yaml
check '#Soc260005Root' argo/root/soc260005-hub-apps.yaml

check '#CommunityProject' argo/projects/community-hubs.yaml
check '#CommunityProject' argo/clusters/community/project.yaml
check '#Nairr250532Project' argo/projects/nairr250532-hubs.yaml
check '#Nairr250532Project' argo/clusters/nairr250532/project.yaml
check '#Soc260005Project' argo/projects/soc260005-hubs.yaml
check '#Soc260005Project' argo/clusters/soc260005/project.yaml

check '#CommunityMonitoringApp' argo/apps/community/monitoring.yaml
check '#CommunityMonitoringApp' argo/clusters/community/monitoring.yaml
check '#CommunityRegistryCacheApp' argo/apps/community/registry-cache.yaml
check '#CommunityRegistryCacheApp' argo/clusters/community/registry-cache.yaml
check '#CommunityJhubProdApp' argo/apps/community/community-jhub-prod.yaml
check '#CommunityJhubProdApp' argo/clusters/community/community-jhub-prod.yaml
check '#CommunityJhubTestApp' argo/apps/community/community-jhub-test.yaml
check '#CommunityJhubTestApp' argo/clusters/community/community-jhub-test.yaml
check '#Nairr250532MainApp' argo/apps/nairr250532/nairr250532-main.yaml
check '#Nairr250532MainApp' argo/clusters/nairr250532/nairr250532-main.yaml
check '#Soc260005StagingApp' argo/apps/soc260005/soc260005-staging.yaml
check '#Soc260005StagingApp' argo/clusters/soc260005/soc260005-staging.yaml
check '#Soc260005ProdApp' argo/apps/soc260005/soc260005-prod.yaml
check '#Soc260005ProdApp' argo/clusters/soc260005/soc260005-prod.yaml

check '#CommunityKustomization' argo/clusters/community/kustomization.yaml
check '#Nairr250532Kustomization' argo/clusters/nairr250532/kustomization.yaml
check '#Soc260005Kustomization' argo/clusters/soc260005/kustomization.yaml
check '#CommunityBootstrapKustomization' argo/bootstrap/community/kustomization.yaml

echo "cue validation passed"
