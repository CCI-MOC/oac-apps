<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# acm-placements

ACM Placement definitions for managed cluster targeting

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"openshift-gitops"` | Namespace where the acm-placements resources are created. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| placements | list | `[]` | Placements to create. Each entry needs a `name` and may set `matchLabels`; the chart always excludes `local-cluster` and tolerates unreachable or unavailable clusters. |
