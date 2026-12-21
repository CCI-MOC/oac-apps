<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# cluster-observability-operator

Install the Cluster Observability Operator (COO)

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"openshift-cluster-observability-operator"` | Namespace where the cluster-observability-operator resources are created. |
| namespaceLabels | object | See the individual settings below. | These operators ship ServiceMonitors written for platform monitoring, so the platform Prometheus must be allowed to read this namespace or the metrics are collected nowhere (MOC-issues #834). |
| namespaceLabels."openshift.io/cluster-monitoring" | string | `"true"` | Allow the platform Prometheus to read this namespace so ServiceMonitors are collected. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `false` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"cluster-observability-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.startingCSV | string | `""` | Version OLM installs first, as a CSV name such as cluster-observability-operator.v1.5.6. Empty installs the channel head. It only matters on a fresh install; OLM ignores it afterwards. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Ui plugin

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| uiPlugin | object | See the individual settings below. | The Monitoring UI plugin adds Observe > Dashboards (Perses) to the console. Its resource name is not configurable: the CRD rejects anything but "monitoring" when spec.type is Monitoring.  Perses is the dashboard frontend. Enabling it here is enough, the operator creates the instance, no separate Perses resource is needed. |
| uiPlugin.perses | object | See the individual settings below. | Settings for perses. |
| uiPlugin.perses.enabled | bool | `true` | Whether perses is enabled. |
| uiPlugin.acm | object | See the individual settings below. | Point the plugin at ACM Observability so the console shows fleet data. Off until MCO is running, which needs object storage. |
| uiPlugin.acm.enabled | bool | `false` | Whether acm is enabled. |
| uiPlugin.acm.thanosQuerierUrl | string | `""` | URL of the ACM Observability Thanos Querier. |
| uiPlugin.acm.alertmanagerUrl | string | `""` | URL of the ACM Observability Alertmanager. |
| uiPlugin.incidents | object | See the individual settings below. | Extra panels, off by default. |
| uiPlugin.incidents.enabled | bool | `false` | Whether incidents is enabled. |
| uiPlugin.clusterHealthAnalyzer | object | See the individual settings below. | Settings for cluster health analyzer. |
| uiPlugin.clusterHealthAnalyzer.enabled | bool | `false` | Whether cluster health analyzer is enabled. |
| uiPlugin.logging | object | See the individual settings below. | Observe > Logs, a plugin of its own. Only where the audit-logging chart runs a LokiStack; reading still needs the cluster-logging-*-view roles. |
| uiPlugin.logging.enabled | bool | `false` | Whether logging is enabled. |
| uiPlugin.logging.lokiStackName | string | `"logging-loki"` | Name of the LokiStack whose logs the plugin reads. |

### Capacity dashboard

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| capacityDashboard | object | See the individual settings below. | Capacity and growth of this hub's MCO. Off for a cluster without MCO, where the panels stay empty. |
| capacityDashboard.perses | object | See the individual settings below. | Settings for perses. |
| capacityDashboard.perses.enabled | bool | `true` | Whether perses is enabled. |
| capacityDashboard.console | object | See the individual settings below. | Settings for console. |
| capacityDashboard.console.enabled | bool | `true` | Whether console is enabled. |
