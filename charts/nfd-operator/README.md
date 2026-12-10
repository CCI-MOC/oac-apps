<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# nfd-operator

Install Node Feature Discovery operator

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"openshift-nfd"` | Namespace where the nfd-operator resources are created. |
| namespaceLabels | object | See the individual settings below. | These operators ship ServiceMonitors written for platform monitoring, so the platform Prometheus must be allowed to read this namespace or the metrics are collected nowhere (MOC-issues #834). |
| namespaceLabels."openshift.io/cluster-monitoring" | string | `"true"` | Allow the platform Prometheus to read this namespace so ServiceMonitors are collected. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"nfd"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Node feature discovery

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| nodeFeatureDiscovery | object | See the individual settings below. | The NodeFeatureDiscovery instance the operator reconciles into a master/worker deployment. |
| nodeFeatureDiscovery.enableTaints | bool | `true` | Needs to be set for taints to take effect |
| nodeFeatureDiscovery.sleepInterval | string | `"60s"` | How long the NFD worker waits between node feature detection runs, e.g. `60s`. |
| nodeFeatureDiscovery.pci | object | See the individual settings below. | Settings for pci. |
| nodeFeatureDiscovery.pci.deviceClassWhitelist | list | See the individual settings below. | 0200 = ethernet, 03 = display (GPUs), 12 = processing accelerator. |
| nodeFeatureDiscovery.pci.deviceLabelFields | list | See the individual settings below. | Settings for device label fields. |

### Gpu devices

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| gpuDevices | list | See the individual settings below. | Settings for gpu devices. |

### Worker tolerations

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| workerTolerations | list | See the individual settings below. | Settings for worker tolerations. |
