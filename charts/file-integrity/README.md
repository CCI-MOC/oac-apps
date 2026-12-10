<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# file-integrity

File Integrity Operator (AIDE) on every node

File integrity monitoring (800-53 SI-7, SI-7(1); 800-171 3.14.1/6/7).
Closes ocp4-moderate file-integrity-exists and
file-integrity-notification-enabled. The NodeHasIntegrityFailure alert
reaches nobody until Alertmanager has a receiver; say so in the SSP.
Re-initialise one node after an intended change:
  oc annotate fileintegrity <name> -n openshift-file-integrity \
    file-integrity.openshift.io/re-init=<node> --overwrite

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"openshift-file-integrity"` | Namespace where the file-integrity resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"file-integrity-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### File integrity

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| fileIntegrity | object | See the individual settings below. | Settings for file integrity. |
| fileIntegrity.name | string | `"all-nodes"` | Name of file integrity. |
| fileIntegrity.nodeSelector | object | See the individual settings below. | All nodes, masters included: they hold etcd, the API servers and the audit logs. The operator's default selects workers only. |
| fileIntegrity.nodeSelector."kubernetes.io/os" | string | `"linux"` | Node selector label `kubernetes.io/os`. |
| fileIntegrity.tolerations | list | See the individual settings below. | Settings for tolerations. |
| fileIntegrity.gracePeriod | int | `900` | Seconds to wait after the AIDE daemon starts on a node before the first integrity scan, giving the node time to finish booting. |
| fileIntegrity.maxBackups | int | `5` | Number of AIDE database backups the operator retains for this FileIntegrity instance. |
| fileIntegrity.extraExcludes | list | `[]` | Paths AIDE should not watch, added to the operator's default config (files/aide.conf) as "!<path>" lines. Each is a regular expression on the host path with the /hostroot prefix the AIDE pod sees, for example /hostroot/etc/lvm/archive. Empty: the operator's own default is used. |
