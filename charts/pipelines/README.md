<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# pipelines

Install the OpenShift Pipelines operator (Tekton)

OpenShift Pipelines (Tekton). Here to build and sign images for the
compliant clusters: Tekton Chains signs what a pipeline produces to
Trusted Artifact Signer, and Enterprise Contract can then refuse anything
unsigned (MOC-issues #812, compliance/APPROVED-SOFTWARE.md).

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| enabled | bool | `false` | Off by default. It brings a large operator and a cluster-wide set of CRDs, and no hub should get it by accident. |
| namespace | string | `"openshift-operators"` | openshift-operators, not a namespace of its own. The operator supports only AllNamespaces install mode, and that namespace already carries the global-operators OperatorGroup -- which is also where openshift-gitops-operator lives. A second AllNamespaces OperatorGroup in its own namespace would work but conflicts with the one here, so this follows the existing precedent instead. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"latest"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"openshift-pipelines-operator-rh"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Chains

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| chains | object | See the individual settings below. | Tekton Chains signing to Trusted Artifact Signer. Off until a cluster has an rhtas instance to sign to; the URLs have no sensible default because they are that cluster's routes.  No deployment patch is needed for the identity. The operator already gives tekton-chains-controller a projected service account token with audience "sigstore", mounted at /var/run/sigstore/cosign/oidc-token -- which is why charts/rhtas sets its Fulcio clientID to sigstore. Fulcio requires the audience to equal clientID, and Chains hardcodes this one, so any other value would make Chains unable to sign at all.  The signing identity is therefore the controller's own service account, system:serviceaccount:openshift-pipelines:tekton-chains-controller, and that is the identity to pin in any verification policy. |
| chains.enabled | bool | `false` | Whether Tekton Chains is configured to sign to Trusted Artifact Signer. |
| chains.fulcioURL | string | `""` | URL of this cluster's Fulcio route (https). |
| chains.rekorURL | string | `""` | URL of this cluster's Rekor route (https). |
| chains.tufURL | string | `""` | URL of this cluster's TUF route (https). |
| chains.oidcIssuer | string | `""` | Must match the cluster's authentication.spec.serviceAccountIssuer, the same value charts/rhtas pins. |
| chains.tokenFile | string | `"/var/run/sigstore/cosign/oidc-token"` | Where the operator mounts the projected token. Changing this means patching a deployment the operator owns, so it is a value rather than a constant only to keep that visible. |
| chains.targetNamespace | string | `"openshift-pipelines"` | Namespace of the TektonConfig. The operator creates TektonConfig "config" itself; this chart sets only the chain fields on it, server-side, and leaves the rest to the operator. |
