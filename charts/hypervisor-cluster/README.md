<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# hypervisor-cluster

Resources for clusters serving as HyperShift KubeVirt hypervisor clusters: per-hosted-cluster namespaces and workarounds for hypervisor-side networking (e.g. patching externalTrafficPolicy on mirror router services).

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"patch-operator"` | Namespace where the hypervisor-cluster resources are created. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| hostedClusters | list | `[]` | Hosted cluster names to create namespaces for. Each creates namespace `clusters-<name>` labeled `massopen.cloud/hosted-cluster: <name>`. |
