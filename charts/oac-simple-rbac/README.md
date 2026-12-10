<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# oac-simple-rbac

Cluster reader + impersonation for a single group

## Values

### Groups

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| groups | list | See the individual settings below. | Settings for groups. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| extraClusterRoles | list | `[]` | A list of additional ClusterRoles that will aggregate to cluster-reader. |
