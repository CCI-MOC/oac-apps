<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# cluster-certificates

API and Ingress LetsEncrypt certificates

## Values

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| clusterDomain | string | `""` | Base DNS domain of the cluster. |

### Certificates

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| certificates | object | See the individual settings below. | Settings for certificates. |
| certificates.issuer_kind | string | `"ClusterIssuer"` | Kind of cert-manager issuer used for the certificates. |
| certificates.issuer_name | string | `"letsencrypt-staging-dns01"` | Name of the cert-manager issuer used for the certificates. |
| certificates.duration | string | `"2160h"` | Requested lifetime for certificates. |
| certificates.renewBefore | string | `"360h"` | How long before expiry certificates is renewed. |
| certificates.api | object | See the individual settings below. | Settings for api. |
| certificates.api.enabled | bool | `true` | Whether api is enabled. |
| certificates.api.certificate_name | string | `"default-api-certificate"` | Name of the generated certificate. |
| certificates.ingress | object | See the individual settings below. | Settings for ingress. |
| certificates.ingress.enabled | bool | `true` | Whether ingress is enabled. |
| certificates.ingress.certificate_name | string | `"default-ingress-certificate"` | Name of the generated certificate. |

### Api server audit

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| apiServerAudit | object | See the individual settings below. | API server audit profile (800-53 AU-2, AU-3, AU-12): closes audit-profile-set. WriteRequestBodies logs the request and response of every write, except for Secrets, service account tokens, token reviews, OAuth clients, routes and MachineConfigs, which stay at Metadata (OpenShift's policy, checked on nist-dev-infra 2026-10-26). Secret values stay out of the log; the bodies of other writes, ConfigMaps included, do not. Changing it rolls the kube-apiservers, one control-plane node at a time.  Hosted clusters: leave this off. Their audit profile is HostedCluster.spec.configuration.apiServer.audit on the hub. |
| apiServerAudit.enabled | bool | `false` | Whether api server audit is enabled. |
| apiServerAudit.profile | string | `"WriteRequestBodies"` | Audit profile written to the cluster APIServer spec.audit.profile: `Default`, `WriteRequestBodies`, or `AllRequestBodies`. `WriteRequestBodies` logs write request and response bodies except for sensitive resources. |

### Api server encryption

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| apiServerEncryption | object | See the individual settings below. | Encryption of Secrets, ConfigMaps, Routes and OAuth tokens in etcd (800-53 SC-28): closes api-server-encryption-provider-cipher. aesgcm, as the hubs already run. Disk encryption covers a disk taken out of the node; this covers etcd data that leaves the node without its keys, such as an etcdctl snapshot or a copy of the member directory. It does not cover etcd-backup's backups, which hold the keys (static_kuberesources). Turning it on makes the API servers rewrite those resources, which takes a while; this shows progress:   oc get openshiftapiserver cluster -o jsonpath='{.status.conditions[?(@.type=="Encrypted")].message}' Turned off, they decrypt everything again.  Do not change or disable it on a hub that is in use. Turning it off decrypts etcd, and changing the type re-encrypts every resource, which stalled nist-dev-infra's masters under load. Set it before the hub carries anything.  Hosted clusters: leave this off. Theirs is HostedCluster.spec.secretEncryption on the hub. |
| apiServerEncryption.enabled | bool | `false` | Whether api server encryption is enabled. |
| apiServerEncryption.type | string | `"aesgcm"` | Encryption type for etcd resources; aesgcm, as the hubs run. |
