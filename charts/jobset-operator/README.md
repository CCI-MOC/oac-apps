<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# jobset-operator

Install the Red Hat build of the JobSet operator

The JobSet operator, which the RHOAI 3.x trainer component requires. The
3.5 trainer will not reconcile without it: it reports "JobSet operator not
installed, please install it first" and holds the DataScienceCluster back
from Ready.
Off by default. Only a cluster on rhoaiVersion 3 with trainer Managed needs
it, and the 2.x trainingoperator it replaces has no such dependency.

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| enabled | bool | `false` | Whether jobset operator is enabled. |
| namespace | string | `"openshift-jobset-operator"` | Namespace where the jobset-operator resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | The operator advertises OwnNamespace and SingleNamespace but not AllNamespaces, so the OperatorGroup has to name a target namespace. An empty spec would leave the install plan unresolved. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable-v1.0"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"job-set"` | The package is "job-set"; the CSV it installs is jobset-operator. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Job set operator

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| jobSetOperator | object | See the individual settings below. | The singleton the operator reconciles. It only accepts the name "cluster". |
| jobSetOperator.name | string | `"cluster"` | Name of job set operator. |
| jobSetOperator.managementState | string | `"Managed"` | Whether the operator manages job set operator (Managed) or leaves it alone (Unmanaged). |
| jobSetOperator.logLevel | string | `"Normal"` | Log level for the JobSet controller manager: `Normal`, `Debug`, `Trace`, or `TraceAll`. Written to JobSetOperator spec.logLevel. |
| jobSetOperator.operatorLogLevel | string | `"Normal"` | Log level for the JobSet operator itself: `Normal`, `Debug`, `Trace`, or `TraceAll`. Written to JobSetOperator spec.operatorLogLevel. |
