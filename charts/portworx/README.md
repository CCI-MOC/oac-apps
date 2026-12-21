<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# portworx

Install Portworx CSI driver on OpenShift

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"portworx"` | Namespace where the portworx resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"portworx-certified"` | Name of the operator Subscription. |
| subscription.source | string | `"certified-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### External secret

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| externalSecret | object | See the individual settings below. | Settings for external secret. |
| externalSecret.secretStore | string | `"aws-secrets-manager"` | ClusterSecretStore that holds the external secret. |
| externalSecret.remoteKey | string | `""` | Secrets Manager key holding the external secret value. |

### Portworx

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| portworx | object | See the individual settings below. | Settings for portworx. |
| portworx.is_default_storage_class | bool | `true` | Whether the generated StorageClass is marked as the cluster default (storageclass.kubernetes.io/is-default-class). |
| portworx.nfs_server | string | `"nfs-server"` | FlashBlade NFS server address or hostname, written to the StorageClass `pure_nfs_server` parameter. |
| portworx.nfs_policy | string | `"export-policy"` | FlashBlade export policy for cleartext NFS mounts (`pure_nfs_policy`). When `portworx.tls` is true, `nfs_tls_policy` is used instead. |
| portworx.tls | bool | `false` | NFS over TLS (RFC 9289): adds xprtsec=tls to the mount options and uses nfs_tls_policy, the realm's TLS export policy, in place of nfs_policy. For compliant clusters. Run tlshd on every node that mounts storage, or every mount fails. Do not mix TLS and cleartext volumes on one cluster: a node with a cleartext mount to the FlashBlade reuses that session for later TLS mounts, and they fail. |
| portworx.nfs_tls_policy | string | `"export-policy-tls"` | FlashBlade export policy used when `portworx.tls` is true; replaces `nfs_policy`. |
| portworx.snapshot_directory | string | `"true"` | as today. quoted, a bare bool renders empty |
| portworx.retain_storage_class | bool | `false` | Also create pure-fb-nfsv4-retain: the same class with reclaimPolicy Retain, for volumes that must outlive their claim (the etcd backups). It is not the default class. |
| portworx.dashboard | object | See the individual settings below. | What the RHOAI dashboard shows for this storage class. |
| portworx.dashboard.display_name | string | `"pure-fb-nfsv4"` | StorageClass display name shown in the RHOAI dashboard (opendatahub.io/sc-config annotation). |
| portworx.dashboard.last_modified | string | `"2026-09-17T00:00:00Z"` | Dashboard `lastModified` timestamp for the StorageClass, used by RHOAI to notice configuration changes. |
| portworx.dashboard.access_modes | object | See the individual settings below. | Settings for access modes. |
| portworx.dashboard.access_modes.ReadWriteOnce | bool | `true` | Whether the RHOAI dashboard offers ReadWriteOnce for this StorageClass. |
| portworx.dashboard.access_modes.ReadWriteMany | bool | `true` | Whether the RHOAI dashboard offers ReadWriteMany for this StorageClass. |
| portworx.dashboard.access_modes.ReadOnlyMany | bool | `false` | Whether the RHOAI dashboard offers ReadOnlyMany for this StorageClass. |
| portworx.dashboard.access_modes.ReadWriteOncePod | bool | `false` | Whether the RHOAI dashboard offers ReadWriteOncePod for this StorageClass. |
| portworx.tolerations | list | See the individual settings below. | Settings for tolerations. |

### Network

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| network | object | See the individual settings below. | Settings for network. |
| network.cidr | string | `""` | CIDR assigned to network. |
| network.range | object | See the individual settings below. | Settings for range. |
| network.range.start | string | `""` | First address in the range allocation range. |
| network.range.end | string | `""` | Last address in the range allocation range. |
| network.routes | list | `[]` | Routes pushed to pods on the storage network by Whereabouts, as a list of route objects; passed verbatim into the NetworkAttachmentDefinition IPAM config. Empty advertises none. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| nodes | list | `[]` | Nodes that get a `br-storage` bridge for the storage network. Each entry needs `name` (node hostname) and `interface` (the physical NIC to enslave); a NodeNetworkConfigurationPolicy is created per node. An optional `vlan` puts the bridge on a `vlan<id>` interface on that NIC instead, for a storage network tagged on a NIC that carries other traffic. |

### Alerts

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| nncpAlert | object | See the individual settings below. | Settings for nncp alert. |
| nncpAlert.enabled | bool | `true` | Warn when a node's br-storage policy is stuck Failing or Aborted, which nmstate does not retry on its own (MOC-issues #855). Only rendered when nodes is set. |
