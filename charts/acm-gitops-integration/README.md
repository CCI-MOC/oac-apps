<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# acm-gitops-integration

Integrates ACM managed clusters with ArgoCD via Placements

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"openshift-gitops"` | Namespace where the acm-gitops-integration resources are created. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| clusterSet | string | `"default"` | ACM ManagedClusterSet the cluster belongs to. |

### Placement

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| placement | object | See the individual settings below. | Settings for placement. |
| placement.name | string | `"all-managed-clusters"` | Name of placement. |

### Argo server

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| argoServer | object | See the individual settings below. | Settings for argo server. |
| argoServer.cluster | string | `"local-cluster"` | Name of the ACM managed cluster where the Argo CD server runs, written to GitOpsCluster spec.argoServer.cluster. `local-cluster` is the hub itself. |
| argoServer.namespace | string | `"openshift-gitops"` | Namespace where the acm-gitops-integration resources are created. |
