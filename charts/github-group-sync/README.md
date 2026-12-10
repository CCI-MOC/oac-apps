<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# github-group-sync

GitHub Group Sync Operator

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"group-sync-operator"` | Namespace where the github-group-sync resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"alpha"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"group-sync-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"community-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| organization | string | `""` | GitHub organization whose teams and users the GroupSync CR syncs into OpenShift groups. |
| schedule | string | `"*/15 * * * *"` | Cron schedule for github group sync. |

### Credentials secret

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| credentialsSecret | object | See the individual settings below. | Settings for credentials secret. |
| credentialsSecret.name | string | `"github-group-sync"` | Name of credentials secret. |

### External secret

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| externalSecret | object | See the individual settings below. | Settings for external secret. |
| externalSecret.secretStore | string | `"aws-secrets-manager"` | ClusterSecretStore that holds the external secret. |
| externalSecret.secretStoreType | string | `"ClusterSecretStore"` | Kind of secret store that holds the external secret. |
| externalSecret.remoteKey | string | `""` | Secrets Manager key holding the external secret value. |
