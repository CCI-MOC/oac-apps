<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# rhacs

Red Hat Advanced Cluster Security operator, Central and/or SecuredCluster, and policies as code

ACS is where HIPAA is assessed (the Compliance Operator has no HIPAA
profile): its compliance standards, runtime detection and network graph.
The intended shape: Central on the hub, and a SecuredCluster in every
cluster, the hub included, each reporting to the hub's Central.
Joining a SecuredCluster to Central needs an init bundle or cluster
registration secret. It is a credential: generate it on Central and
deliver it through the secret store, never through git.

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"rhacs-operator"` | Namespace where the rhacs resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `false` | The operator supports AllNamespaces only: an OperatorGroup with no target namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"rhacs-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| stackroxNamespace | string | `"stackrox"` | Namespace for Central and SecuredCluster. |
| securityPolicies | list | `[]` | SecurityPolicy CRs (config.stackrox.io), synced into Central by its config-controller and locked against UI edits. Each is {name, spec}. Write every scope entry with clusterLabel: {}, label: {} and namespaceLabel: {}: the controller fills them in, and without them ArgoCD sees a difference forever. |

### Central

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| central | object | See the individual settings below. | Settings for central. |
| central.enabled | bool | `false` | Whether central is enabled. |
| central.spec | object | `{}` | Central CR spec, verbatim. |

### Secured cluster

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| securedCluster | object | See the individual settings below. | Settings for secured cluster. |
| securedCluster.enabled | bool | `false` | Whether secured cluster is enabled. |
| securedCluster.clusterName | string | `""` | Name shown in ACS; also what policy scopes match on. |
| securedCluster.centralEndpoint | string | `""` | Central's route host:443, or central.<ns>.svc:443 when Central is local. |
| securedCluster.spec | object | `{}` | Anything else in the SecuredCluster spec, verbatim. |

### Operator RBAC policy

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| operatorRbacPolicy | object | See the individual settings below. | Settings for operatorRbacPolicy. |
| operatorRbacPolicy.enabled | bool | `true` | Whether the admission policy is created. Under OLMv0 the operator's SecuredCluster and Central roles aggregate into the namespace edit and admin roles (RHSB-2026-022), so anyone with edit in a namespace, the OpenShift Pipelines pipeline account included, could create a SecuredCluster and have the operator bind its sensor account to cluster-wide roles. The policy admits a create or update of either kind only from a caller that can already list Secrets and update Deployments cluster-wide. |
| operatorRbacPolicy.validationActions | list | `["Deny","Audit"]` | What the binding does on a refusal. Deny and Audit refuses and records it; Audit and Warn only records it and warns the caller, for finding who would be refused before turning Deny on. |
