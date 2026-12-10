<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# kueue-operator

Install the Red Hat Build of Kueue operator

The Red Hat Build of Kueue, which RHOAI 3.x requires in place of the kueue
component embedded in the DataScienceCluster.
Off by default. This operator and an embedded kueue claim the same
ClusterQueues and LocalQueues, so a cluster only turns this on once the
rhoai chart sets dataScienceCluster.components.kueue to Unmanaged for it.

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| enabled | bool | `false` | Whether kueue operator is enabled. |
| namespace | string | `"openshift-kueue-operator"` | Namespace where the kueue-operator resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `false` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable-v1.4"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"kueue-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Kueue

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| kueue | object | See the individual settings below. | The cluster-wide Kueue instance the operator reconciles. |
| kueue.name | string | `"cluster"` | Name of kueue. |
| kueue.managementState | string | `"Managed"` | Whether the operator manages kueue (Managed) or leaves it alone (Unmanaged). |
| kueue.frameworks | list | See the individual settings below. | Settings for frameworks. |
