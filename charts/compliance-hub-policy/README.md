<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# compliance-hub-policy

Make a compliant hub refuse HostedClusters and NodePools that are not compliant

## Values

### Validation actions

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| validationActions | list | See the individual settings below. | Deny rejects. [Warn, Audit] reports without rejecting, for a first look at what an existing hub would refuse. |

### Hosted cluster

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| hostedCluster | object | See the individual settings below. | Settings for hosted cluster. |
| hostedCluster.requireFips | bool | `true` | HostedCluster.spec.fips. Fixed at creation. |
| hostedCluster.auditProfiles | list | See the individual settings below. | spec.configuration.apiServer.audit.profile must be one of these. Empty list: not checked. |
| hostedCluster.requireSecretEncryption | bool | `true` | spec.secretEncryption must be set (etcd encryption of Secrets). |

### Node pool

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| nodePool | object | See the individual settings below. | Settings for node pool. |
| nodePool.requiredConfig | list | See the individual settings below. | ConfigMaps every NodePool must list in spec.config. The node hardening one comes from the compliance-node-hardening chart (nodePool.enabled). |

### Storage

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| storage | object | See the individual settings below. | Settings for storage. |
| storage.requireNfsTls | bool | `true` | FlashBlade StorageClasses and volumes must mount with xprtsec=tls (templates/storage-tls.yaml). Pair with portworx.tls: true in the hub's Portworx values, or the Portworx class itself is refused. |
