<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# github-oauth

OpenShift OAuth configuration for GitHub identity provider

## Values

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| clientID | string | `""` | OAuth client ID used by github oauth. |
| secretName | string | `"github-oauth-client-secret"` | Name of the Kubernetes Secret holding github oauth credentials. |
| mappingMethod | string | `"claim"` | OAuth claim mapping method: claim or lookup. |
| organizations | list | `[]` | GitHub organizations whose members may log in. Mutually exclusive with `teams`; the chart fails if both are set. |
| teams | list | `[]` | GitHub teams allowed to log in, in `<org>/<team>` form. Mutually exclusive with `organizations`. |

### External secret

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| externalSecret | object | See the individual settings below. | Settings for external secret. |
| externalSecret.secretStore | string | `"aws-secrets-manager"` | ClusterSecretStore that holds the external secret. |
| externalSecret.secretStoreType | string | `"ClusterSecretStore"` | Kind of secret store that holds the external secret. |
| externalSecret.remoteKey | string | `""` | Secrets Manager key holding the external secret value. |
