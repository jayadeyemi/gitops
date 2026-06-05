package validate

#GitOpsRepo: "https://gitlab.com/jetstream-cloud/jetstream2/eot/hubs/gitops.git"
#ConfigRepo: "https://gitlab.com/jetstream-cloud/jetstream2/eot/hubs/config.git"
#KubeServer: "https://kubernetes.default.svc"
#CreateNamespace: "CreateNamespace=true"

#SafeTargetRevision: string & =~"^(main|[a-z0-9-]+-v[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{4}Z)$"

#ArgocdMetadata: {
	namespace: "argocd"
	name:      string
	annotations?: [string]: string
	...
}

#RootApp: {
	apiVersion: "argoproj.io/v1alpha1"
	kind:       "Application"
	metadata:  #ArgocdMetadata
	spec: {
		project: "default"
		destination: {
			server:    #KubeServer
			namespace: "argocd"
			...
		}
		source: {
			repoURL:         #GitOpsRepo
			targetRevision: "main"
			path:           string
			directory?:     _|_
			...
		}
		syncPolicy: {
			automated: {
				prune:    true
				selfHeal: true
				...
			}
			syncOptions: [...string] & [#CreateNamespace, ...]
			...
		}
		...
	}
	...
}

#CommunityRoot: #RootApp & {
	metadata: name: "community-hub-apps"
	spec: source: path: "argo/clusters/community"
}

#Nairr250532Root: #RootApp & {
	metadata: name: "nairr250532-hub-apps"
	spec: source: path: "argo/clusters/nairr250532"
}

#Soc260005Root: #RootApp & {
	metadata: name: "soc260005-hub-apps"
	spec: source: path: "argo/clusters/soc260005"
}

#DisabledLegacyRoot: {
	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "hub-apps-legacy-disabled"
		namespace: "argocd"
		...
	}
	data: {
		"README.md": string
		...
	}
	...
}

#WildcardWhitelist: [{
	group: "*"
	kind:  "*"
}]

#AppProject: {
	apiVersion: "argoproj.io/v1alpha1"
	kind:       "AppProject"
	metadata:  #ArgocdMetadata
	spec: {
		description: string
		sourceRepos: [
			#ConfigRepo,
			#GitOpsRepo,
		]
		destinations: [...{
			namespace: string
			server:    #KubeServer
			...
		}]
		clusterResourceWhitelist:    #WildcardWhitelist
		namespaceResourceWhitelist: #WildcardWhitelist
		...
	}
	...
}

#CommunityProject: #AppProject & {
	metadata: name: "community-hubs"
	spec: destinations: [
		{namespace: "argocd"},
		{namespace: "monitoring"},
		{namespace: "registry-cache"},
		{namespace: "kube-system"},
		{namespace: "jhub-prod"},
		{namespace: "jhub-test"},
	]
}

#Nairr250532Project: #AppProject & {
	metadata: name: "nairr250532-hubs"
	spec: destinations: [
		{namespace: "argocd"},
		{namespace: "jhub"},
	]
}

#Soc260005Project: #AppProject & {
	metadata: name: "soc260005-hubs"
	spec: destinations: [
		{namespace: "argocd"},
		{namespace: "jhub-staging"},
		{namespace: "jhub-prod"},
	]
}

#HelmEnv: {
	name:  string
	value: string
	...
}

#HelmSecretsApp: {
	apiVersion: "argoproj.io/v1alpha1"
	kind:       "Application"
	metadata:  #ArgocdMetadata
	spec: {
		project: string
		destination: {
			server:    #KubeServer
			namespace: string
			...
		}
		source: {
			repoURL:         #ConfigRepo
			targetRevision: #SafeTargetRevision
			path:           "."
			directory?:     _|_
			plugin: {
				name: "helm-secrets"
				env:  [...#HelmEnv]
				...
			}
			...
		}
		syncPolicy: {
			automated?: {
				prune:    true
				selfHeal?: true
				...
			}
			syncOptions: [...string] & [#CreateNamespace, ...]
			...
		}
		...
	}
	...
}

#CommunityMonitoringApp: #HelmSecretsApp & {
	metadata: name: "community-monitoring"
	spec: {
		project: "community-hubs"
		destination: namespace: "monitoring"
		syncPolicy: syncOptions: [
			#CreateNamespace,
			"ServerSideApply=true",
			"DisableClientSideApplyMigration=true",
		]
		source: plugin: env: [
			{name: "HELM_CHART", value: "prometheus-community/kube-prometheus-stack"},
			{name: "HELM_VERSION", value: "84.3.0"},
			{name: "VALUES_1", value: "projects/community/values/monitoring.yaml"},
			{name: "VALUES_2", value: "projects/community/secrets/monitoring.sops.yaml"},
		]
	}
}

#CommunityRegistryCacheApp: #HelmSecretsApp & {
	metadata: name: "community-registry-cache"
	spec: {
		project: "community-hubs"
		destination: namespace: "registry-cache"
		source: plugin: env: [
			{name: "HELM_CHART", value: "projects/community/charts/registry-cache"},
			{name: "HELM_VERSION", value: "0.1.0"},
			{name: "VALUES_1", value: "projects/community/values/registry-cache.yaml"},
		]
	}
}

#CommunityJhubProdApp: #HelmSecretsApp & {
	metadata: name: "community-jhub-prod"
	spec: {
		project: "community-hubs"
		destination: namespace: "jhub-prod"
		syncPolicy: automated: {
			prune:    true
			selfHeal: true
		}
		source: plugin: env: [
			{name: "HELM_CHART", value: "jupyterhub/jupyterhub"},
			{name: "HELM_VERSION", value: "4.3.4"},
			{name: "VALUES_1", value: "projects/community/values/base.yaml"},
			{name: "VALUES_2", value: "projects/community/values/prod.yaml"},
			{name: "VALUES_3", value: "projects/community/values/prod-static-homes.yaml"},
			{name: "VALUES_4", value: "projects/community/values/prod-access.yaml"},
			{name: "VALUES_5", value: "projects/community/secrets/binderhub-hub-service-token-prod.values.sops.yaml"},
			{name: "VALUES_6", value: "projects/community/secrets/prod-access.sops.yaml"},
		]
	}
}

#CommunityJhubTestApp: #HelmSecretsApp & {
	metadata: name: "community-jhub-test"
	spec: {
		project: "community-hubs"
		destination: namespace: "jhub-test"
		syncPolicy: automated: {
			prune: true
			selfHeal?: _|_
		}
		source: plugin: env: [
			{name: "HELM_CHART", value: "jupyterhub/jupyterhub"},
			{name: "HELM_VERSION", value: "4.3.4"},
			{name: "VALUES_1", value: "projects/community/values/base.yaml"},
			{name: "VALUES_2", value: "projects/community/values/test.yaml"},
			{name: "VALUES_3", value: "projects/community/values/test-static-homes.yaml"},
			{name: "VALUES_4", value: "projects/community/values/test-access.yaml"},
			{name: "VALUES_5", value: "projects/community/values/openstack-authz.yaml"},
			{name: "VALUES_6", value: "projects/community/secrets/binderhub-hub-service-token.values.sops.yaml"},
			{name: "VALUES_7", value: "projects/community/secrets/test-access.sops.yaml"},
		]
	}
}

#Nairr250532MainApp: #HelmSecretsApp & {
	metadata: name: "nairr250532-main"
	spec: {
		project: "nairr250532-hubs"
		destination: namespace: "jhub"
		source: plugin: env: [
			{name: "HELM_CHART", value: "jupyterhub/jupyterhub"},
			{name: "HELM_VERSION", value: "4.3.2"},
			{name: "VALUES_1", value: "projects/nairr250532/values/base.yaml"},
			{name: "VALUES_2", value: "projects/nairr250532/values/prod.yaml"},
			{name: "VALUES_3", value: "projects/nairr250532/secrets/prod.sops.yaml"},
		]
	}
}

#Soc260005StagingApp: #HelmSecretsApp & {
	metadata: name: "soc260005-staging"
	spec: {
		project: "soc260005-hubs"
		destination: namespace: "jhub-staging"
		source: plugin: env: [
			{name: "HELM_CHART", value: "jupyterhub/jupyterhub"},
			{name: "HELM_VERSION", value: "4.3.2"},
			{name: "VALUES_1", value: "projects/soc260005/values/base.yaml"},
			{name: "VALUES_2", value: "projects/soc260005/values/staging.yaml"},
			{name: "VALUES_3", value: "projects/soc260005/secrets/staging.sops.yaml"},
		]
	}
}

#Soc260005ProdApp: #HelmSecretsApp & {
	metadata: name: "soc260005-prod"
	spec: {
		project: "soc260005-hubs"
		destination: namespace: "jhub-prod"
		source: plugin: env: [
			{name: "HELM_CHART", value: "jupyterhub/jupyterhub"},
			{name: "HELM_VERSION", value: "4.3.2"},
			{name: "VALUES_1", value: "projects/soc260005/values/base.yaml"},
			{name: "VALUES_2", value: "projects/soc260005/values/prod.yaml"},
			{name: "VALUES_3", value: "projects/soc260005/secrets/prod.sops.yaml"},
		]
	}
}

#Kustomization: {
	apiVersion: "kustomize.config.k8s.io/v1beta1"
	kind:       "Kustomization"
	resources:  [...string]
	...
}

#CommunityKustomization: #Kustomization & {
	resources: [
		"project.yaml",
		"registry-cache.yaml",
		"monitoring.yaml",
		"community-jhub-prod.yaml",
		"community-jhub-test.yaml",
	]
}

#Nairr250532Kustomization: #Kustomization & {
	resources: [
		"project.yaml",
		"nairr250532-main.yaml",
	]
}

#Soc260005Kustomization: #Kustomization & {
	resources: [
		"project.yaml",
		"soc260005-staging.yaml",
		"soc260005-prod.yaml",
	]
}

#CommunityBootstrapKustomization: #Kustomization & {
	namespace: "argocd"
	resources: [
		"namespace.yaml",
		"https://raw.githubusercontent.com/argoproj/argo-cd/v3.3.9/manifests/install.yaml",
		"argocd-cmp-cm.yaml",
	]
	patches: [
		{path: "patches/workload-resources.yaml"},
		{path: "patches/repo-server-helm-secrets.yaml"},
	]
}
