<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# external-dns-operator

Install External DNS operator

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"external-dns-operator"` | Namespace where the external-dns-operator resources are created. |
| namespaceLabels | object | See the individual settings below. | These operators ship ServiceMonitors written for platform monitoring, so the platform Prometheus must be allowed to read this namespace or the metrics are collected nowhere (MOC-issues #834). |
| namespaceLabels."openshift.io/cluster-monitoring" | string | `"true"` | Allow the platform Prometheus to read this namespace so ServiceMonitors are collected. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable-v1"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"external-dns-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| externaldns | list | `[]` | ExternalDNS instances to create. Each entry needs a `name` and `credentials` (the AWS credentials Secret); set `externalSecret.remoteKey` to have the chart create that Secret from the secret store. Optional fields `assumeRoleArn`, `domains`, `zones`, `labelFilter`, `hostnameAnnotation`, `fqdnTemplate`, and `service` are passed to the ExternalDNS CR. |
