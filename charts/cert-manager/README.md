<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# cert-manager

Red Hat cert-manager operator with Let's Encrypt ClusterIssuer and Certificates

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"cert-manager-operator"` | Namespace where the cert-manager resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `false` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable-v1"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"openshift-cert-manager-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| guardrails | object | `{}` | NetworkPolicies and quotas for this chart's namespaces (cert-manager-operator, cert-manager), keyed by namespace. Settings are described in charts/namespace-guardrails/templates/_guardrails.tpl. |

### Aws

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| aws | object | See the individual settings below. | Settings for aws. |
| aws.region | string | `"us-east-1"` | AWS region used by aws. |
| aws.roleArn | string | `""` | IAM role ARN assumed by aws. |
| aws.hostedZoneID | string | `""` | Optional. When left empty, cert-manager auto-discovers the Route53 hosted zone via ListHostedZonesByName. Set this to pin a specific zone (e.g. to disambiguate public/private zones with the same name). |

### Letsencrypt

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| letsencrypt | object | See the individual settings below. | Settings for letsencrypt. |
| letsencrypt.email | string | `""` | Contact email registered for certificate expiry and revocation notices. |
| letsencrypt.production_server | string | `"https://acme-v02.api.letsencrypt.org/directory"` | Whether to use the Let's Encrypt production ACME server. |
| letsencrypt.staging_server | string | `"https://acme-staging-v02.api.letsencrypt.org/directory"` | Whether to use the Let's Encrypt staging ACME server. |
| letsencrypt.cluster_issuers | object | See the individual settings below. | Settings for cluster issuers. |
| letsencrypt.cluster_issuers.enabled | bool | `false` | Whether cluster issuers is enabled. |

### Monitoring

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| monitoring | object | See the individual settings below. | Settings for monitoring. |
| monitoring.enabled | bool | `true` | Whether monitoring is enabled. |
