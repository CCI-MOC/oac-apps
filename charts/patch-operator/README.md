<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# patch-operator

Install patch-operator for enforcing resource labels and annotations

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"patch-operator"` | Namespace where the patch-operator resources are created. |
| namespaceLabels | object | See the individual settings below. | These operators ship ServiceMonitors written for platform monitoring, so the platform Prometheus must be allowed to read this namespace or the metrics are collected nowhere (MOC-issues #834). |
| namespaceLabels."openshift.io/cluster-monitoring" | string | `"true"` | Allow the platform Prometheus to read this namespace so ServiceMonitors are collected. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `false` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"alpha"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"patch-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"community-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |
| subscription.config | object | See the individual settings below. | OLM injects spec.config.resources into the operator's Deployment and re-enforces it across pod restarts and operator upgrades. The default manager limit (500Mi) OOM-kills the controller, which takes down its mpatch.kb.io admission webhook and freezes every ArgoCD sync that contains a Patch resource. Raising the ceiling keeps the webhook available. |
| subscription.config.resources | object | See the individual settings below. | Resource requests and limits for config. |
| subscription.config.resources.requests | object | See the individual settings below. | Resource requests for config. |
| subscription.config.resources.requests.cpu | string | `"100m"` | CPU request for config. |
| subscription.config.resources.requests.memory | string | `"256Mi"` | Memory request for config. |
| subscription.config.resources.limits | object | See the individual settings below. | Resource limits for config. |
| subscription.config.resources.limits.memory | string | `"1Gi"` | Memory limit for config. |
