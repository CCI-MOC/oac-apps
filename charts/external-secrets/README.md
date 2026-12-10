<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# external-secrets

External Secrets Operator with ClusterSecretStore configurations

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"external-secrets"` | Namespace where the external-secrets resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `false` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable-v1"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"openshift-external-secrets-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Clustersecretstores

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| clustersecretstores | object | See the individual settings below. | Settings for clustersecretstores. |
| clustersecretstores.aws | object | See the individual settings below. | Settings for aws. |
| clustersecretstores.aws.enabled | bool | `true` | Whether aws is enabled. |
| clustersecretstores.aws.region | string | `"us-east-1"` | AWS region used by aws. |
| clustersecretstores.aws.roleArn | string | `""` | IAM role ARN assumed by aws. |
| clustersecretstores.aws.conditions | list | `[]` | Optional ClusterSecretStore conditions that restrict which namespaces may use this store. Entries are passed through verbatim to the External Secrets Operator; empty allows all namespaces. |
| clustersecretstores.openshift-config | object | See the individual settings below. | Settings for openshift config. |
| clustersecretstores.openshift-config.enabled | bool | `false` | Whether openshift config is enabled. |

### Service account

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| serviceAccount | object | See the individual settings below. | Settings for service account. |
| serviceAccount.name | string | `"external-secrets-sa"` | Name of service account. |
