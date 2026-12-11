<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# acm

Advanced Cluster Management

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"open-cluster-management"` | Namespace where the acm resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"release-2.17"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"advanced-cluster-management"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Multi cluster hub

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| multiClusterHub | object | See the individual settings below. | Settings for multi cluster hub. |
| multiClusterHub.availabilityConfig | string | `"Basic"` | MultiClusterHub availability mode: `Basic` or `High`. `High` deploys redundant hub components for high availability. |

### Cim

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| cim | object | See the individual settings below. | Settings for cim. |
| cim.enabled | bool | `false` | Whether cim is enabled. |
| cim.agentservice_database_size | string | `"100Gi"` | Storage request for the AgentServiceConfig database volume, e.g. `100Gi`. Applied only when `cim.enabled` is true. |
| cim.agentservice_filesystem_size | string | `"500Gi"` | Storage request for the AgentServiceConfig filesystem volume, e.g. `500Gi`. Applied only when `cim.enabled` is true. |
| cim.agentservice_image_size | string | `"200Gi"` | Storage request for the AgentServiceConfig image volume, e.g. `200Gi`. Applied only when `cim.enabled` is true. |
| cim.pull_secret_name | string | `"pull-secret"` | Name of the Secret in `cim.inventory_namespace` that the InfraEnv uses as its pull secret. The chart creates a `pull-secret` ExternalSecret there by default; point this at another Secret only if you manage it yourself. |
| cim.location | string | `"DataCenter"` | Value of the `agentclusterinstalls.extensions.hive.openshift.io/location` label on the InfraEnv and discovered agents; groups hosts by site. |
| cim.inventory_namespace | string | `"hardware-inventory"` | Namespace for the CIM hardware inventory. The chart creates it and puts the InfraEnv, pull-secret ExternalSecret, and agent provisioning Role there. |
| cim.inventory_name | string | `"hardware-inventory"` | Name of the InfraEnv and the value of its `infraenvs.agent-install.openshift.io` label, used to associate discovered hosts with this inventory. |
| cim.additionalNTPSources | list | See the individual settings below. | Settings for additional ntpsources. |
| cim.kernelArguments | list | `[]` | Extra kernel arguments for the discovery image, e.g. [{operation: append, value: fips=1}]. |
| cim.osImages | list | `[]` | The discovery ISOs the image service downloads at startup, as a list of `{openshiftVersion, cpuArchitecture, version, url}`. Empty keeps the operator's own list, which on MCE 5.0 is twelve ISOs from mirror.openshift.com: a hub without Internet access then crash-loops the image service and sits at `Pending`. Point the URLs at a copy the hub can reach (the `iso-mirror` chart). The image service uses the system roots to check the server's certificate. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| guardrails | object | `{}` | NetworkPolicies and quotas for ACM's namespaces on the hub, including the ones ACM creates itself (open-cluster-management-agent-addon and others), keyed by namespace. Settings are described in charts/namespace-guardrails/templates/_guardrails.tpl. |
