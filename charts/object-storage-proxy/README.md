<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# object-storage-proxy

An in-cluster reverse proxy that exposes object storage at a stable,
default-trusted endpoint: `https://storage.massopen.cloud`. It lets any
workload in the cluster reach object storage over TLS without custom CA
configuration.

The chart lives in `charts/object-storage-proxy`.

## How it works

The design chains three constraints together:

1. Public DNS needs a stable IP, so the Service is given a pinned
   ClusterIP.
2. A default-trusted certificate needs a public DNS name, so a Let's
   Encrypt certificate is issued for `storage.massopen.cloud`.
3. The proxy needs to reach the backend on a separate network, so it
   attaches to a secondary Multus network.

A public A record maps `storage.massopen.cloud` to the pinned ClusterIP.
Because a ClusterIP is served locally by each cluster's kube-proxy, a
single DNS record resolves to the local proxy in every cluster that uses
the same service CIDR, and traffic never leaves the cluster. The record
points at an internal address, so the name only resolves usefully from
inside the cluster.

## Components

Proxy (`templates/daemonset.yaml`)
: An HAProxy DaemonSet, running one instance per node. It terminates TLS
  on 8443 and serves plain HTTP on 8080,
  forwarding to the backend. `/healthz` backs the liveness and readiness
  probes. An init container concatenates the certificate and key into the
  single bundle HAProxy expects. Timeouts, thread count, connection limits
  and resource requests/limits are tuned for object storage transfers via
  the `proxy` values.

Service (`templates/service.yaml`)
: A ClusterIP Service with a pinned `clusterIP` (default `172.31.0.53`),
  publishing ports 443 (https) and 80 (http). The pinned IP is what the
  public DNS record targets.

Certificate (`templates/externalsecret.yaml`)
: The Let's Encrypt certificate is issued out of band (DNS-01) and stored
  in AWS Secrets Manager. An ExternalSecret pulls `tls.crt` and `tls.key`
  into a `kubernetes.io/tls` secret that the proxy mounts. Rendered only
  when `externalSecret.remoteKey` is set.

Backend routing (`templates/configmap.yaml`)
: The HAProxy config defines a secure and an insecure backend pointing at
  `backend.address`. When `backend.host` is set, it overrides the Host
  header and the TLS SNI sent upstream; otherwise the incoming Host header
  is forwarded unchanged. The secure backend verifies the upstream
  certificate when `backend.verify` is set, optionally against a custom CA
  supplied in `backend.cacert`; otherwise verification is disabled.

Secondary network (`templates/nad.yaml`)
: A NetworkAttachmentDefinition creates a bridge network with whereabouts
  IPAM. The proxy pods attach to it so they can reach the backend object
  storage server, which lives on a separate L2 network. By default it uses
  `br-storage`, the bridge the portworx chart creates on the FlashBlade
  realm's NFS network.

Dedicated S3 network (`templates/nncp.yaml`)
: A realm can have a dedicated S3 network: a second VLAN and subnet, set
  with the `s3_network` block in everpure-moc, whose S3 server does not
  serve NFS. Set `network.vlan` and `network.nodes` to use it. The chart
  then creates, per node, a NodeNetworkConfigurationPolicy with a
  `vlan<id>` interface on the node's storage NIC and a `br-s3` bridge on
  top of it, neither with an address. The NetworkAttachmentDefinition
  switches to `br-s3`, and the proxy runs only on the listed nodes: on any
  other node the bridge CNI would create an empty `br-s3` with no uplink,
  and the proxy there would fail its share of every client's requests.
  `network.cidr` and `network.range` are then the S3 subnet, and
  `backend.address` is the realm's S3 interface address.

## Operational notes

- The pinned ClusterIP must fall within the service CIDR of every target
  cluster and must be free. A cluster with a different service CIDR will
  reject the Service. Confirm the CIDR before deploying to a new cluster.
- The public record points at a private (RFC1918) address, so it only
  resolves usefully inside the cluster. Host-network pods that bypass
  cluster DNS cannot use it, the same as any ClusterIP.
- Certificate issuance and renewal happen out of band; the chart only
  consumes the result from Secrets Manager.
- `network.cidr`, `network.range.start`, and `network.range.end` are required
  by the templates but have no chart defaults, so they do not appear in the
  values table. Set them in the cluster values file.

## Values

### Backend

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| backend | object | See the individual settings below. | Upstream object-storage endpoint and TLS settings. |
| backend.address | string | `""` | Address of the upstream object-storage server; required. |
| backend.cacert | string | `""` | Custom CA certificate (PEM) to validate the backend certificate against. Only used when backend.verify is true; when empty, HAProxy verifies against its default trust store. With verify on and no backend.host, HAProxy is told to check the certificate against backend.address: otherwise it takes the name from each request's Host header, which the backend's certificate does not carry. |
| backend.host | string | `""` | Override the Host header (and TLS SNI for the secure backend) sent to the backend. When empty, requests are forwarded with the Host header from the incoming client request unchanged. |
| backend.verify | bool | `false` | Whether HAProxy verifies the backend's TLS certificate on the secure backend. Defaults to false, which preserves the previous behaviour of not validating the upstream certificate. |

### Certificate

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| certificate | object | See the individual settings below. | Certificate issued for the proxy endpoint. |
| certificate.dnsName | string | `""` | DNS name the proxy certificate is issued for. |
| certificate.duration | string | `"2160h"` | Requested certificate lifetime. |
| certificate.renewBefore | string | `"360h"` | How long before expiry cert-manager renews the certificate. |
| certificate.secretName | string | `"object-storage-certificate"` | Name of the Secret holding the issued certificate. |

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"object-storage-proxy"` | Namespace where the proxy, Service, certificate secret, and network attachment are created. |

### Network

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| network | object | See the individual settings below. | Secondary Multus network used to reach object storage. |
| network.name | string | `"storage-network"` | Name of the secondary Multus network the proxy pods attach to. |
| network.nodes | list | `[]` | Nodes that get br-s3, each with `name` (the node name) and `interface` (its storage NIC, as in the portworx chart's nodes). Only used, and then required, when network.vlan is set. |
| network.vlan | string | unset (use br-storage) | VLAN of the FlashBlade realm's dedicated S3 network (its s3_network block in everpure-moc). When set, the chart creates a br-s3 bridge on that VLAN on each node in network.nodes, attaches the proxy to br-s3 instead of portworx's br-storage, and runs the proxy only on those nodes. Unset keeps the proxy on br-storage, the realm's NFS network. |

### Placement

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| nodeSelector | object | See the individual settings below. | Which nodes run a proxy pod. Empty means every node, which is the default because it is what every cluster using this chart has always had.  It is worth setting. The proxy reaches object storage over a secondary Multus network, and a node whose br-storage bridge has no physical uplink cannot reach the backend at all. The pod still starts, still passes its own readiness probe -- which only checks HAProxy's frontend -- and is still registered as a Service endpoint. Because the Service is internalTrafficPolicy: Cluster, every client in the cluster then has its requests spread across working and non-working proxies alike, and sees HAProxy's "503 <NOSRV>" for a share of them. Pod placement does not affect who can reach the Service, so there is nothing to gain from running a proxy on a node that cannot serve one.  compliant-dev-infra hit exactly this on its three masters (MOC-issues #842). Whether the other hubs have it too is unverified. |
| tolerations | list | See the individual settings below. | Tolerations for the proxy pods. The default tolerates any NoSchedule taint so the proxy runs on tainted nodes such as our GPU nodes. Note that this is also what places a pod on a master; nodeSelector above is the way to keep it off one, since narrowing this would stop the proxy running on tainted GPU nodes where it is wanted. |

### Proxy

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| proxy | object | See the individual settings below. | HAProxy runtime settings. |
| proxy.access_log | bool | `true` | Log requests to stdout (haproxy access logging). |
| proxy.backendCheck | bool | `true` | Add a TCP health check to the backend server so HAProxy detects an unreachable backend instead of failing live requests. |
| proxy.command | list | `["haproxy","-f","/usr/local/etc/haproxy/haproxy.cfg","-db"]` | Command for the haproxy container. The router image starts the OpenShift router by default, so run haproxy directly. Empty keeps the image's own entrypoint, which is what Docker Hub's image needs. |
| proxy.image | string | `"registry.redhat.io/openshift4/ose-haproxy-router-rhel9@sha256:7c6fdf8ebe292dea8a5e92742d071b9392b94741e6d6482738c2dc459cb9921c"` | HAProxy container image used for the proxy. Red Hat's, by digest: Docker Hub's Alpine build loads OpenSSL's default provider only, not the FIPS one, which a compliant cluster fails (verify.sh T-31 to T-33). Red Hat ships HAProxy only inside the OpenShift router image, so `command` below runs haproxy in place of the router. An upstream image can still be set here, with `command` and `securityContext` to match. |
| proxy.maxconn | int | `2000` | Maximum concurrent connections, applied globally and per backend server. Memory scales roughly with maxconn, so raise the memory limit if you increase this. |
| proxy.resources | object | See the individual settings below. | Resource requests and limits for the HAProxy container. HAProxy is memory-light and CPU-bound on TLS; scale cpu with throughput and memory with maxconn. |
| proxy.resources.limits.cpu | string | `"2"` | CPU limit for the HAProxy container. |
| proxy.resources.limits.memory | string | `"512Mi"` | Memory limit for the HAProxy container. |
| proxy.resources.requests.cpu | string | `"250m"` | CPU request for the HAProxy container. |
| proxy.resources.requests.memory | string | `"128Mi"` | Memory request for the HAProxy container. |
| proxy.securityContext | object | `{"allowPrivilegeEscalation":false,"capabilities":{"add":["NET_BIND_SERVICE"],"drop":["ALL"]}}` | Security context for the haproxy container. The router image's haproxy binary carries a file capability, and under restricted-v2 (a random non-root UID with every capability dropped) the kernel refuses to exec it with "Operation not permitted"; keeping NET_BIND_SERVICE is enough, and restricted-v2 admits it (#406 failed on this, reverted in #408). Empty adds nothing, which is what Docker Hub's image needs. |
| proxy.threads | int | `2` | Number of HAProxy worker threads. Set this to match the CPU limit: HAProxy counts host CPUs, not the cgroup limit, so leaving it to auto-detect oversubscribes threads on a limited container. |
| proxy.timeouts | object | See the individual settings below. | HAProxy timeouts. client and server are inactivity timeouts; raise them for large object transfers, especially over slow links. |
| proxy.timeouts.client | string | `"300s"` | Client inactivity timeout. |
| proxy.timeouts.connect | string | `"5s"` | Timeout for establishing a backend connection. |
| proxy.timeouts.httpKeepAlive | string | `"10s"` | Idle keep-alive timeout for client connections. |
| proxy.timeouts.httpRequest | string | `"10s"` | Timeout for receiving an HTTP request. |
| proxy.timeouts.queue | string | `"30s"` | Maximum time a request may wait in a backend queue. |
| proxy.timeouts.server | string | `"300s"` | Backend inactivity timeout. |

### Service

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| service.clusterIP | string | `"172.31.0.53"` | Pinned ClusterIP the public DNS record targets; required. |
