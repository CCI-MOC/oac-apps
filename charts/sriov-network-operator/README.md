<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# sriov-network-operator

Install SR-IOV Network operator

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"openshift-sriov-network-operator"` | Namespace where the sriov-network-operator resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"sriov-network-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |
