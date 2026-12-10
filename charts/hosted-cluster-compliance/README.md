<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# hosted-cluster-compliance

Hub-side compliance resources for a hosted cluster, in its clusters-<name> namespace.

## Values

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| clusterName | string | `""` | Set by the hosted-cluster-compliance ApplicationSet from the cluster's directory under hosted-clusters/<hub>/. |

### Audit error alert

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| auditErrorAlert | object | See the individual settings below. | An AuditLogError alert for the hosted API servers, evaluated on the hub where their metrics are scraped (user workload monitoring), in the cluster's clusters-<name> namespace (NIST 800-53 AU-5). |
| auditErrorAlert.enabled | bool | `true` | Whether audit error alert is enabled. |
