<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# keycloak-oauth

OpenShift OAuth configuration for Keycloak identity provider

## Values

### Keycloak

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| keycloak | object | See the individual settings below. | Settings for keycloak. |
| keycloak.name | string | `"mocsso"` | Name of keycloak. |
| keycloak.mappingMethod | string | `"claim"` | OAuth claim mapping method: claim or lookup. |
| keycloak.clientID | string | `""` | OAuth client ID used by keycloak. |
| keycloak.secretName | string | `"keycloak-client-secret"` | Name of the Kubernetes Secret holding keycloak credentials. |
| keycloak.issuer | string | `"https://sso.massopen.cloud/realms/moc"` | Certificate issuer used for keycloak. |
| keycloak.extraScopes | list | See the individual settings below. | Settings for extra scopes. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| tokenConfig | object | `{}` | Rendered verbatim into spec.tokenConfig of the OAuth resource, e.g. {accessTokenMaxAgeSeconds: 86400, accessTokenInactivityTimeout: 10m0s}. |

### External secret

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| externalSecret | object | See the individual settings below. | Settings for external secret. |
| externalSecret.secretStore | string | `"aws-secrets-manager"` | ClusterSecretStore that holds the external secret. |
| externalSecret.secretStoreType | string | `"ClusterSecretStore"` | Kind of secret store that holds the external secret. |
| externalSecret.remoteProperty | string | `"client_secret"` | Property within the Secrets Manager entry that holds the OAuth client secret, written to remoteRef.property. Defaults to `client_secret`. |
| externalSecret.remoteKey | string | `""` | Secrets Manager key holding the external secret value. |
