<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# iso-mirror

Serve the RHCOS discovery ISOs to the hub's image service without Internet access

MCE 5.0's image service downloads every ISO in its list at startup and exits
if one fails. Its default list is twelve ISOs from mirror.openshift.com. A hub
with no route there crash-loops the service, and the MultiClusterHub stays
`Pending`. This chart is a small nginx behind a Route that serves the ISOs the
hub does use, and `acm`'s `cim.osImages` points the image service at it.

The ISOs are not in git. Copy each one onto the volume and check it against
Red Hat's `sha256sum.txt` (the steps are in the hub's values file). The Route's
certificate has to chain to a public CA, because the image service checks it
against the system roots and ignores its own CA file. Off unless the hub's
values set `enabled`.

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| enabled | bool | `false` | Whether to render anything. Off by default: only a hub that cannot reach mirror.openshift.com needs this. |
| namespace | string | `"multicluster-engine"` | Namespace of the file server. It must be the one the image service runs in, or its NetworkPolicies cannot name it. |
| host | string | `""` | Host of the Route. It must match the URLs in `acm`'s `cim.osImages`. The router's certificate has to chain to a public CA: the image service downloads with the system roots and ignores its own CA file. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| image | string | `"registry.redhat.io/ubi9/nginx-124@sha256:2f104052d7f322a6882431633e96c3882fd56259c6b39c0c271b44224913c679"` | The web server image, by digest. A Red Hat image, so it passes the registry allowlist and runs on FIPS nodes. |

### Storage

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| storage | object | See the individual settings below. | Settings for the volume the ISOs live on. |
| storage.size | string | `"5Gi"` | Size of the volume. An x86_64 ISO is about 1.4 GiB; leave room for the next release's. |
| storage.storageClassName | string | `""` | StorageClass of the volume. It has to give ReadWriteMany, because a rollout starts the new pod before the old one stops. Empty means the cluster default. |
