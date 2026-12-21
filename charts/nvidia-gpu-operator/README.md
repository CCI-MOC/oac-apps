<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# nvidia-gpu-operator

Install NVIDIA GPU operator

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"nvidia-gpu-operator"` | Namespace where the nvidia-gpu-operator resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"gpu-operator-certified"` | Name of the operator Subscription. |
| subscription.source | string | `"certified-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Cluster policy

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| clusterPolicy | object | See the individual settings below. | Knobs on the gpu-cluster-policy ClusterPolicy. The rest of the spec is fixed in the template; only the settings that plausibly differ per cluster are here. |
| clusterPolicy.driver | object | See the individual settings below. | Settings for driver. |
| clusterPolicy.driver.enabled | bool | `true` | Disable on clusters where the NVIDIA driver is pre-installed on the host. |
| clusterPolicy.driver.autoUpgrade | bool | `true` | Whether the GPU operator upgrades the NVIDIA driver automatically when a new version is available. |
| clusterPolicy.driver.maxParallelUpgrades | int | `1` | Maximum number of nodes upgraded in parallel during a driver upgrade. |
| clusterPolicy.driver.maxUnavailable | string | `"25%"` | Maximum number or percentage of nodes that may be unavailable during a driver upgrade, written as a string, e.g. `25%`. |
| clusterPolicy.mig | object | See the individual settings below. | "single" exposes one MIG profile per node; "mixed" exposes all of them. |
| clusterPolicy.mig.strategy | string | `"single"` | MIG strategy: `single` exposes one MIG profile per node; `mixed` exposes all profiles. Only relevant on MIG-capable GPUs. |
| clusterPolicy.dcgm | object | See the individual settings below. | GPU telemetry: DCGM (dcgm), its exporter and its ServiceMonitor (dcgmExporter) and the operator's node status exporter (nodeStatusExporter). They read the host driver, so a cluster whose GPUs are all bound to vfio-pci for VMs has nothing for them to collect and should turn them off rather than keep Services and ServiceMonitors that never get a target. |
| clusterPolicy.dcgm.enabled | bool | `true` | Whether the DCGM telemetry daemon is enabled. |
| clusterPolicy.dcgmExporter | object | See the individual settings below. | Settings for dcgm exporter. |
| clusterPolicy.dcgmExporter.enabled | bool | `true` | Whether the DCGM exporter is enabled. |
| clusterPolicy.dcgmExporter.serviceMonitor | object | See the individual settings below. | Settings for service monitor. |
| clusterPolicy.dcgmExporter.serviceMonitor.enabled | bool | `true` | Whether service monitor is enabled. |
| clusterPolicy.nodeStatusExporter | object | See the individual settings below. | Settings for node status exporter. |
| clusterPolicy.nodeStatusExporter.enabled | bool | `true` | Whether the node status exporter is enabled. |
| clusterPolicy.gdrcopy | object | See the individual settings below. | Settings for gdrcopy. |
| clusterPolicy.gdrcopy.enabled | bool | `false` | Whether the operator loads the gdrcopy driver (gdrdrv) on GPU nodes. Pods that set NVIDIA_GDRCOPY=enabled need it. |
| clusterPolicy.sandboxWorkloads | object | See the individual settings below. | Settings for sandbox workloads. |
| clusterPolicy.sandboxWorkloads.enabled | bool | `false` | Whether sandbox workloads is enabled. |
| clusterPolicy.sandboxWorkloads.defaultWorkload | string | `"container"` | What a GPU node does when it has no nvidia.com/gpu.workload.config label: container (driver and device plugin, GPUs for pods) or vm-passthrough (vfio-pci, GPUs for KubeVirt VMs). Only read when enabled is true. |
| clusterPolicy.tolerations | list | See the individual settings below. | Applied to every operator-managed daemonset. Must cover the taints that nfd-operator's NodeFeatureRule puts on GPU nodes, or those nodes end up with the driver stack unschedulable and zero allocatable GPUs. |
