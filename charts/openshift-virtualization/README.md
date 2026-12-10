<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# openshift-virtualization

Install OpenShift Virtualization (KubeVirt HyperConverged) operator

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"openshift-cnv"` | Namespace where the openshift-virtualization resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"kubevirt-hyperconverged"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Workload tolerations

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| workloadTolerations | list | See the individual settings below. | Tolerations for the workload daemonsets (virt-handler, bridge-marker, kube-cni-linux-bridge-plugin), so they can run on tainted nodes such as our GPU nodes. Rendered into spec.workloads.nodePlacement.tolerations. Note that HCO rejects changes to this field while VMs exist. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| permittedHostDevices | object | `{}` | Host PCI devices VMs may request, rendered verbatim into spec.permittedHostDevices. For GPU passthrough with the NVIDIA GPU Operator in vm-passthrough mode, its sandbox device plugin advertises the GPUs, so KubeVirt must not run its own (externalResourceProvider):   permittedHostDevices:     pciHostDevices:       - pciDeviceSelector: "10DE:2330"         resourceName: nvidia.com/GH100_H100_SXM5_80GB         externalResourceProvider: true |
| maxHotplugRatio | string | `nil` | spec.liveUpdateConfiguration.maxHotplugRatio; unset keeps HCO's default (4). Set 1 on GPU hypervisors: at 4, a VM over 63 vCPUs gets a virtual IOMMU and QEMU refuses to pass it host devices. 1 turns CPU and memory hotplug off for every VM on the cluster. |

### Storage profile patch

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| storageProfilePatch | object | See the individual settings below. | Settings for storage profile patch. |
| storageProfilePatch.storageClassName | string | `"pure-fb-nfsv4"` | StorageClass used for storage profile patch persistent storage. |
