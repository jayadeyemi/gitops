#!/usr/bin/env python3
"""Validate cluster-scoped Argo roots for JS2 hubs."""

from __future__ import annotations

from pathlib import Path
import sys

import yaml


ROOT = Path(__file__).resolve().parents[1]
ARGO_ROOT = ROOT / "argo"
ROOT_DIR = ARGO_ROOT / "root"

SAFE_ROOTS = {
    "community-hub-apps.yaml": {
        "name": "community-hub-apps",
        "path": "argo/clusters/community",
    },
    "nairr250532-hub-apps.yaml": {
        "name": "nairr250532-hub-apps",
        "path": "argo/clusters/nairr250532",
    },
    "soc260005-hub-apps.yaml": {
        "name": "soc260005-hub-apps",
        "path": "argo/clusters/soc260005",
    },
}


def load_yaml(path: Path) -> dict:
    data = yaml.safe_load(path.read_text())
    if not isinstance(data, dict):
        raise ValueError(f"{path} did not parse as a single YAML object")
    return data


def expect(condition: bool, msg: str, errors: list[str]) -> None:
    if not condition:
        errors.append(msg)


def validate_root(path: Path, expected: dict, errors: list[str]) -> None:
    data = load_yaml(path)
    expect(data.get("kind") == "Application", f"{path.name}: kind must be Application", errors)
    expect(data.get("metadata", {}).get("name") == expected["name"], f"{path.name}: unexpected metadata.name", errors)
    src = data.get("spec", {}).get("source", {})
    expect(src.get("repoURL", "").endswith("/hubs/gitops.git"), f"{path.name}: repoURL must target hubs/gitops.git", errors)
    expect(src.get("path") == expected["path"], f"{path.name}: unexpected source.path", errors)
    expect("directory" not in src, f"{path.name}: directory source must not be used", errors)


def validate_legacy_disabled(errors: list[str]) -> None:
    path = ROOT_DIR / "app-of-apps.yaml"
    data = load_yaml(path)
    expect(data.get("kind") == "ConfigMap", "app-of-apps.yaml: legacy aggregate root must be disabled as ConfigMap", errors)
    expect(
        data.get("metadata", {}).get("name") == "hub-apps-legacy-disabled",
        "app-of-apps.yaml: unexpected metadata.name for disabled legacy root",
        errors,
    )


def validate_project(name: str, expected_namespaces: set[str], errors: list[str]) -> None:
    path = ARGO_ROOT / "projects" / f"{name}.yaml"
    data = load_yaml(path)
    expect(data.get("kind") == "AppProject", f"{path.name}: kind must be AppProject", errors)
    expect(data.get("metadata", {}).get("name") == name, f"{path.name}: metadata.name mismatch", errors)
    destinations = data.get("spec", {}).get("destinations", [])
    actual_namespaces = {item.get("namespace") for item in destinations}
    expect(actual_namespaces == expected_namespaces, f"{path.name}: destinations mismatch", errors)


def validate_apps(app_dir: str, expected_project: str, expected_apps: set[str], errors: list[str]) -> None:
    dir_path = ARGO_ROOT / "apps" / app_dir
    actual_files = {path.name for path in dir_path.glob("*.yaml")}
    expect(actual_files == expected_apps, f"{dir_path}: unexpected app file set", errors)
    for path in dir_path.glob("*.yaml"):
        data = load_yaml(path)
        expect(data.get("kind") == "Application", f"{path.name}: kind must be Application", errors)
        expect(data.get("spec", {}).get("project") == expected_project, f"{path.name}: spec.project mismatch", errors)


def validate_cluster_bundle(cluster_name: str, expected_resources: list[str], errors: list[str]) -> None:
    path = ARGO_ROOT / "clusters" / cluster_name / "kustomization.yaml"
    data = load_yaml(path)
    expect(data.get("kind") == "Kustomization", f"{path}: kind must be Kustomization", errors)
    expect(data.get("resources") == expected_resources, f"{path}: resources mismatch", errors)
    bundle_dir = path.parent
    for resource in expected_resources:
        expect((bundle_dir / resource).exists(), f"{path}: missing bundled resource {resource}", errors)


def validate_community_bootstrap(errors: list[str]) -> None:
    bootstrap_dir = ARGO_ROOT / "bootstrap" / "community"
    kustomization_path = bootstrap_dir / "kustomization.yaml"
    data = load_yaml(kustomization_path)
    expect(data.get("kind") == "Kustomization", f"{kustomization_path}: kind must be Kustomization", errors)
    expect(data.get("namespace") == "argocd", f"{kustomization_path}: namespace must be argocd", errors)
    expect(
        data.get("resources")
        == [
            "namespace.yaml",
            "https://raw.githubusercontent.com/argoproj/argo-cd/v3.3.9/manifests/install.yaml",
            "argocd-cmp-cm.yaml",
        ],
        f"{kustomization_path}: resources mismatch",
        errors,
    )
    expect(
        data.get("patches")
        == [
            {"path": "patches/workload-resources.yaml"},
            {"path": "patches/repo-server-helm-secrets.yaml"},
        ],
        f"{kustomization_path}: patches mismatch",
        errors,
    )
    for relative in [
        "namespace.yaml",
        "argocd-cmp-cm.yaml",
        "patches/workload-resources.yaml",
        "patches/repo-server-helm-secrets.yaml",
        "README.md",
    ]:
        expect((bootstrap_dir / relative).exists(), f"{bootstrap_dir}: missing {relative}", errors)

    cmp_text = (bootstrap_dir / "argocd-cmp-cm.yaml").read_text()
    expect("name: helm-secrets" in cmp_text, "argocd-cmp-cm.yaml: missing helm-secrets plugin", errors)
    expect("--include-crds" in cmp_text, "argocd-cmp-cm.yaml: helm template must include CRDs", errors)
    expect("sops -d" in cmp_text, "argocd-cmp-cm.yaml: plugin must decrypt SOPS values", errors)

    repo_patch = (bootstrap_dir / "patches" / "repo-server-helm-secrets.yaml").read_text()
    for required in ["install-sops", "argocd-cmp-server", "sops-age-key", "ephemeral-storage: 1Gi"]:
        expect(required in repo_patch, f"repo-server-helm-secrets.yaml: missing {required}", errors)

    resources_patch = (bootstrap_dir / "patches" / "workload-resources.yaml").read_text()
    for required in [
        "argocd-applicationset-controller",
        "argocd-dex-server",
        "argocd-notifications-controller",
        "argocd-redis",
        "argocd-server",
        "argocd-application-controller",
        "ephemeral-storage",
    ]:
        expect(required in resources_patch, f"workload-resources.yaml: missing {required}", errors)


def main() -> int:
    errors: list[str] = []

    validate_legacy_disabled(errors)
    for file_name, expected in SAFE_ROOTS.items():
        validate_root(ROOT_DIR / file_name, expected, errors)

    validate_project("community-hubs", {"argocd", "monitoring", "registry-cache", "kube-system", "jhub-prod", "jhub-test"}, errors)
    validate_project("nairr250532-hubs", {"argocd", "jhub"}, errors)
    validate_project("soc260005-hubs", {"argocd", "jhub-staging", "jhub-prod"}, errors)

    validate_apps("community", "community-hubs", {"monitoring.yaml", "registry-cache.yaml", "community-jhub-prod.yaml", "community-jhub-test.yaml"}, errors)
    validate_apps("nairr250532", "nairr250532-hubs", {"nairr250532-main.yaml"}, errors)
    validate_apps("soc260005", "soc260005-hubs", {"soc260005-staging.yaml", "soc260005-prod.yaml"}, errors)
    validate_cluster_bundle(
        "community",
        ["project.yaml", "registry-cache.yaml", "monitoring.yaml", "community-jhub-prod.yaml", "community-jhub-test.yaml"],
        errors,
    )
    validate_cluster_bundle(
        "nairr250532",
        ["project.yaml", "nairr250532-main.yaml"],
        errors,
    )
    validate_cluster_bundle(
        "soc260005",
        ["project.yaml", "soc260005-staging.yaml", "soc260005-prod.yaml"],
        errors,
    )
    validate_community_bootstrap(errors)

    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1

    print("cluster-root validation passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
