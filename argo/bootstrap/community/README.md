# Community Hub ArgoCD Bootstrap

This overlay installs ArgoCD for `community-hub` and keeps the repo-server
`helm-secrets` CMP plus workload resource requests in Git.

Apply it after the Magnum cluster exists and before applying
`argo/root/community-hub-apps.yaml`:

```bash
kubectl --kubeconfig "$KUBECONFIG" create namespace argocd \
  --dry-run=client -o yaml | kubectl --kubeconfig "$KUBECONFIG" apply -f -
kubectl --kubeconfig "$KUBECONFIG" -n argocd create secret generic sops-age-key \
  --from-file=keys.txt="$HOME/.config/sops/age/keys.txt" \
  --dry-run=client -o yaml | kubectl --kubeconfig "$KUBECONFIG" apply -f -
kubectl --kubeconfig "$KUBECONFIG" apply --server-side --force-conflicts -k argo/bootstrap/community
kubectl --kubeconfig "$KUBECONFIG" -n argocd rollout status \
  deploy/argocd-repo-server --timeout=900s
kubectl --kubeconfig "$KUBECONFIG" apply -n argocd -f argo/root/community-hub-apps.yaml
```

The SOPS AGE key stays outside Git. Reapply this overlay after an ArgoCD upgrade
or cluster rebuild.
