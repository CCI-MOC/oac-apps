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
