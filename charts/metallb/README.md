<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# metallb

Deploy MetalLB with L2 advertisement

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"metallb-system"` | Namespace where the metallb resources are created. |
| namespaceLabels | object | See the individual settings below. | These operators ship ServiceMonitors written for platform monitoring, so the platform Prometheus must be allowed to read this namespace or the metrics are collected nowhere (MOC-issues #834). |
| namespaceLabels."openshift.io/cluster-monitoring" | string | `"true"` | Allow the platform Prometheus to read this namespace so ServiceMonitors are collected. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `false` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.name | string | `"metallb-operator"` | Name of the operator Subscription. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |

### Speaker tolerations

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| speakerTolerations | list | See the individual settings below. | Settings for speaker tolerations. |
