<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# cluster-admins

Bind cluster-admin to identity provider groups

This is what lets a cluster drop `kubeadmin` (ocp4 `kubeadmin-removed`): an
administrator who signs in through SSO must hold `cluster-admin` before the
`kubeadmin` secret is deleted. The chart only binds groups; their members
come from the identity provider.

## Values

### Administrators

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| groups | list | `[]` | Identity provider groups bound to `cluster-admin`. With the OpenID groups claim, OpenShift creates each group at login from the identity provider's, so whoever manages membership there grants cluster-admin here. Name groups that exist for this cluster alone. Empty renders nothing. |
