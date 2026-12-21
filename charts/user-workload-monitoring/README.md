<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# user-workload-monitoring

Enable and tune OpenShift user workload monitoring

The switch that turns user workload monitoring on, in the config map the
cluster monitoring operator reads. Note what this object is not: the workload
prometheus never reads it, so workload retention set here would silently do
nothing. The platform block below does belong here, it configures the
prometheus that reads this very object.

## Values

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| enable | bool | `true` | Whether user workload monitoring is enabled. |
| clusterName | string | `""` | ManagedCluster name from the ApplicationSets; set as `cluster` on platform alerts that lack it and as external label `cluster_name` on the workload prometheus, for workload alerts. |

### Platform

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| platform | object | See the individual settings below. | Tuning for the platform prometheus, the one in openshift-monitoring. On by default: the install mounts emptyDir there, so without this a cluster that has no values file keeps its history only as long as the pod lives, and Argo still shows it healthy. Switching it on rebuilds the stateful set once, which drops what emptyDir holds; that history goes with the next restart anyway. A cluster that must not have a volume sets enabled: false.  At about 4,700 bytes per series and day this holds 15 days up to roughly 600,000 series. A hub carries more and raises both in values/<hub>/local-cluster/, once it has run long enough to be measured. |
| platform.enabled | bool | `true` | Whether platform is enabled. |
| platform.retention | string | `"15d"` | How long the platform Prometheus in openshift-monitoring retains samples, e.g. `15d`. The retention alerts require whole days. |
| platform.retentionSize | string | `"40GiB"` | Two independent limits, as below. The size cap is what protects the volume. |
| platform.volume | object | See the individual settings below. | Settings for volume. |
| platform.volume.size | string | `"50Gi"` | Requested storage size for volume. |
| platform.volume.storageClassName | string | `""` | Same reasoning as for the workload volume below. |

### Prometheus

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| prometheus | object | See the individual settings below. | Tuning for the workload prometheus, which is a different config map in a different namespace. The two are kept apart on purpose. |
| prometheus.retention | string | `"15d"` | Two independent limits. Whichever is reached first wins, so the size cap is what actually protects the volume when a busy namespace outruns the window. |
| prometheus.retentionSize | string | `"18GiB"` | Size cap for the user workload Prometheus TSDB, e.g. `18GiB`. Whichever of `retention` or this cap is reached first wins. |
| prometheus.volume | object | See the individual settings below. | Settings for volume. |
| prometheus.volume.size | string | `"20Gi"` | Under the size cap above, so prometheus stops before the volume does. |
| prometheus.volume.storageClassName | string | `""` | Left unset on purpose, so the cluster's default storage class is used: "The default storage class can be used and storageClassName can be omitted in the spec", OCP 4.21 Storage, Using Container Storage Interface. Naming one here would pin a per cluster fact into a chart that runs on several. Set it in the values for a cluster whose default is wrong, which is where facts about a cluster belong. |

### Retention alerts

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| retentionAlerts | object | See the individual settings below. | The stock volume alert fires below 3 percent free, too late to save a retention window. The day threshold is derived from each retention above, so it follows a cluster that sets something other than 15d. |
| retentionAlerts.enabled | bool | `true` | Whether retention alerts is enabled. |
| retentionAlerts.volumeFullRatio | float | `0.85` | Fraction of a Prometheus volume in use that triggers the volume-filling alert, e.g. `0.85` for 85%. |

### Hub alerts

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| hubAlertmanager | object | See the individual settings below. | Workload alerts to the hub; MCO only does this for the platform prometheus. |
| hubAlertmanager.enabled | bool | `false` | Whether to send workload alerts to the hub Alertmanager. |
| hubAlertmanager.mode | string | `""` | How the hub takes alerts, as MCO does for the platform: `route` (ACM 2.17, the Alertmanager route and its router CA) or `mtls` (ACM 5.0, observatorium-api with a client certificate). Follows the hub's ACM version. |
| hubAlertmanager.host | string | `""` | route: `alertmanager-open-cluster-management-observability.apps.<hub domain>`; mtls: `observatorium-api-open-cluster-management-observability.apps.<hub domain>` |
| hubAlertmanager.secretSuffix | string | `""` | Suffix of MCO's secrets, the start of the hub's cluster ID; changes only when the hub is reinstalled. |
