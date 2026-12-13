<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# rhtas

Install Red Hat Trusted Artifact Signer (Sigstore)

Red Hat Trusted Artifact Signer: Sigstore, as Fulcio, Rekor, Trillian,
a certificate transparency log, TUF and a timestamp authority.

Why this and not the rest of the developer suite: rhtas-operator v1.5.1
declares features.operators.openshift.io/fips-compliant=true, and so does
the Pipelines operator. The other two parts, rhtpa-operator and rhdh,
declare false -- trustd is Rust with bundled aws-lc and the portal image
carries a non-certified OpenSSL. Installing something flagged non-FIPS on
a cluster whose purpose is the FIPS claim undercuts the claim, so this
chart covers the signing half only (compliance/RHADS-PLAN.md).

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| enabled | bool | `false` | Off by default. It is a large install and no hub should get it by accident. |
| namespace | string | `"openshift-operators"` | openshift-operators, for the same reason as the pipelines chart: the operator supports only AllNamespaces install mode, and that namespace already carries the global-operators OperatorGroup. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"rhtas-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Securesign

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| securesign | object | See the individual settings below. | The Securesign instance: Fulcio, Rekor, Trillian, the certificate transparency log, TUF and the timestamp authority. |
| securesign.namespace | string | `"trusted-artifact-signer"` | The Securesign CR gets its own namespace; only the operator lives in openshift-operators. |
| securesign.name | string | `"securesign"` | Name of the Securesign CR. |
| securesign.resources | object | See the individual settings below. | CPU and memory for the Sigstore components, as a standard `resources` block per component. Empty sets nothing and leaves the operator's defaults, which is no requests or limits at all, and fails the Compliance Operator's resource-requests-limits-in-deployment rule. Components the Securesign CR cannot size are Rekor's Redis and Trillian's MySQL: the CRD has no field for them.  A limit set too low restarts a component that signs, so set them from observed use with room to spare. |
| securesign.resources.ctlog | object | `{}` | Certificate transparency log (ctlog). |
| securesign.resources.fulcio | object | `{}` | Fulcio, the certificate authority. |
| securesign.resources.rekor | object | `{}` | Rekor's server. |
| securesign.resources.trillianServer | object | `{}` | Trillian's log server. |
| securesign.resources.trillianSigner | object | `{}` | Trillian's log signer. |
| securesign.resources.tuf | object | `{}` | The TUF server. |
| securesign.oidc | object | See the individual settings below. | Who Fulcio will issue signing certificates to.  Deliberately the cluster's own service account issuer rather than a Keycloak client. Keyless signing from a pipeline authenticates with a projected service account token, so the issuer that matters is the cluster's, and the identity is the service account rather than a person. That removes a moc-keycloak dependency the earlier plan assumed, and it is the right shape: a pipeline is not a person and should not sign as one.  issuer must match the cluster's authentication.spec.serviceAccountIssuer exactly, or Fulcio rejects the token. Fulcio requires the identity token's audience to equal clientID exactly. Mismatch is rejected with "There was an error processing the identity token", which says nothing about audiences; the reason is only in the fulcio-server log ("expected audience X got [Y]"). sigstore is the ecosystem's conventional audience, so cosign and Tekton Chains need no extra configuration -- changing it here means every signer must pass `--audience` to match. |
| securesign.oidc.issuer | string | `""` | OIDC issuer Fulcio trusts; must equal the cluster's authentication.spec.serviceAccountIssuer exactly. |
| securesign.oidc.clientID | string | `"sigstore"` | Audience Fulcio requires on the identity token. |
| securesign.oidc.type | string | `"kubernetes"` | Fulcio issuer type; kubernetes for service account tokens. |
| securesign.organizationName | string | `"Massachusetts Open Cloud"` | Names on the certificates this instance issues. Cosmetic, but they show up in every signature and in Rekor, so they are worth setting deliberately rather than leaving as the operator's "Red Hat". |

### Storage

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| securesign.storage | object | See the individual settings below. | Storage for the components that keep state. These are declared rather than left to the operator for one reason: the operator defaults retain: true, so the volumes outlive the Securesign. On a redeploy it then refuses the new CR with "accessModes is immutable when a PVC name is not specified", because it cannot tell whether the surviving volume matches. Naming each PVC makes a rebuild reuse it instead of failing, which is the property a GitOps chart has to have.  storageClass empty means the cluster default. On the compliant clusters that is pure-fb-nfsv4, so Trillian's MySQL and Rekor's log sit on NFS -- the same shape as the ACS Postgres stalls in MOC-issues #845. |
| securesign.storage.trillian | object | See the individual settings below. | Volume for Trillian's MySQL database. |
| securesign.storage.trillian.name | string | `"trillian-mysql"` | Name of the PersistentVolumeClaim, so a rebuild reuses it. |
| securesign.storage.trillian.size | string | `"5Gi"` | Requested size of the volume. |
| securesign.storage.trillian.accessModes | list | `["ReadWriteOnce"]` | Access modes of the PersistentVolumeClaim. |
| securesign.storage.trillian.retain | bool | `true` | Whether the volume is kept when the Securesign is deleted. |
| securesign.storage.trillian.storageClass | string | `""` | StorageClass for the volume; empty means the cluster default. |
| securesign.storage.rekor | object | See the individual settings below. | Volume for Rekor's transparency log. |
| securesign.storage.rekor.name | string | `"rekor-securesign-pvc"` | Name of the PersistentVolumeClaim, so a rebuild reuses it. |
| securesign.storage.rekor.size | string | `"5Gi"` | Requested size of the volume. |
| securesign.storage.rekor.accessModes | list | `["ReadWriteOnce"]` | Access modes of the PersistentVolumeClaim. |
| securesign.storage.rekor.retain | bool | `true` | Whether the volume is kept when the Securesign is deleted. |
| securesign.storage.rekor.storageClass | string | `""` | StorageClass for the volume; empty means the cluster default. |
| securesign.storage.tuf | object | See the individual settings below. | Volume for the TUF repository. |
| securesign.storage.tuf.name | string | `"tuf"` | Name of the PersistentVolumeClaim, so a rebuild reuses it. |
| securesign.storage.tuf.size | string | `"100Mi"` | Requested size of the volume. |
| securesign.storage.tuf.accessModes | list | `["ReadWriteOnce"]` | Access modes of the PersistentVolumeClaim. |
| securesign.storage.tuf.retain | bool | `true` | Whether the volume is kept when the Securesign is deleted. |
| securesign.storage.tuf.storageClass | string | `""` | StorageClass for the volume; empty means the cluster default. |
