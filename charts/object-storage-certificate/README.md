<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# object-storage-certificate

Request a certificate for `storage.massopen.cloud`, the hostname used by the [object-storage-proxy](../object-storage-proxy), and use a [PushSecret] to sync the generated certificate to our AWS secret store. This allos the secret to be consumed by the in-cluster object storage proxy on multiple clusters.

[pushsecret]: https://external-secrets.io/latest/guides/pushsecrets/

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"object-storage-certificate"` | Namespace where the object-storage-certificate resources are created. |

### Aws

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| aws | object | See the individual settings below. | Settings for aws. |
| aws.roleArn | string | `""` | ARN of the IAM role associated with the ServiceAccount (required). |
| aws.region | string | `"us-east-1"` | AWS region used by aws. |
| aws.hostedZoneID | string | `""` | Route53 hosted zone ID for massopen.cloud (required). |

### Letsencrypt

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| letsencrypt | object | See the individual settings below. | Settings for letsencrypt. |
| letsencrypt.server | string | `"https://acme-staging-v02.api.letsencrypt.org/directory"` | ACME directory URL used by the Let's Encrypt Issuer. Defaults to the staging endpoint; use the production directory before issuing the real certificate. |
| letsencrypt.email | string | `""` | Contact email registered for certificate expiry and revocation notices. |

### Cert manager

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| certManager | object | See the individual settings below. | Location of the cert-manager controller ServiceAccount. It is granted permission to request tokens for the object-storage-certificate ServiceAccount so the Route53 DNS-01 solver can authenticate to AWS. |
| certManager.namespace | string | `"cert-manager"` | Namespace where the object-storage-certificate resources are created. |
| certManager.serviceAccountName | string | `"cert-manager"` | cert-manager controller ServiceAccount granted permission to mint tokens for the object-storage-certificate ServiceAccount, so the Route53 DNS-01 solver can authenticate to AWS. |

### Certificate

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| certificate | object | See the individual settings below. | Settings for certificate. |
| certificate.dnsName | string | `"storage.massopen.cloud"` | DNS name the certificate is issued for; it must be in the Route53 hosted zone and be the name clients use. |
| certificate.secretName | string | `"object-storage-certificate"` | Name of the Kubernetes Secret holding certificate credentials. |
| certificate.duration | string | `"2160h"` | Requested lifetime for certificate. |
| certificate.renewBefore | string | `"360h"` | How long before expiry certificate is renewed. |

### Push secret

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| pushSecret | object | See the individual settings below. | Push the generated certificate back to AWS Secrets Manager via external-secrets. |
| pushSecret.enabled | bool | `true` | Whether push secret is enabled. |
| pushSecret.remoteKey | string | `"cluster/common/object-storage-proxy/certificate"` | Secrets Manager key holding the push secret value. |
| pushSecret.secretStore | object | See the individual settings below. | Settings for secret store. |
| pushSecret.secretStore.name | string | `"aws-secrets-manager"` | Name of secret store. |
| pushSecret.secretStore.kind | string | `"ClusterSecretStore"` | Kind of the secret store that receives the certificate: `ClusterSecretStore` (default) or `SecretStore`. |
