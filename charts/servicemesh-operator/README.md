<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# servicemesh-operator

Install Red Hat OpenShift Service Mesh operator

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| enabled | bool | `true` | Whether servicemesh operator is enabled. |
| namespace | string | `"openshift-operators"` | Namespace where the servicemesh-operator resources are created. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | Both majors ship on stable. |
| subscription.name | string | `""` | Picked from `names` by meshVersion unless a cluster sets this. |
| subscription.names | object | See the individual settings below. | Settings for names. |
| subscription.names.2 | string | `"servicemeshoperator"` | OLM package name for Service Mesh 2.x, selected when `meshVersion` is 2 unless `subscription.name` is set. |
| subscription.names.3 | string | `"servicemeshoperator3"` | OLM package name for Service Mesh 3.x, selected when `meshVersion` is 3 unless `subscription.name` is set. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| meshVersion | int | `2` | Which Service Mesh major to install. RHOAI 2.x needs 2 for KServe Serverless; RHOAI 3.x needs the networking.istio.io/v1 CRDs that only 3 ships, for its data-science-gateway. Never both: they own the same CRDs. |
