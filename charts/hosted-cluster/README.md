<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# hosted-cluster

HyperShift hosted cluster deployment (Agent and KubeVirt platforms)

## Values

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| clusterName | string | `""` | Name of the hosted cluster. |
| baseDomain | string | `""` | baseDomain and managementCluster are per-hub values with no safe default. They are supplied by the hub-level values file (hosted-clusters/<hub>/values.yaml) and enforced with `required` in the templates, so they fail closed if unset. |
| managementCluster | string | `""` | Name of the management (hub) cluster that hosts this cluster. |
| hcpInternalDomain | string | `""` | hcpInternalDomain is a per-hub value with no safe default (fail-closed like baseDomain). hcpExternalDomain is optional and inherits hcpInternalDomain when empty; they differ only when the shared router serves both externally-NAT'd and internal-only names. See docs/superpowers/specs/2026-08-28-hosted-cluster-address-dns-design.md |
| hcpExternalDomain | string | `""` | External DNS domain for hosted control-plane endpoints; inherits hcpInternalDomain when empty. |
| controllerAvailabilityPolicy | string | `"HighlyAvailable"` | Availability policy for hosted control-plane controllers. |
| fips | bool | `false` | Whether to install the cluster in FIPS mode. |
| olmCatalogPlacement | string | `"management"` | Where OLM catalog pods for the hosted cluster run: `management` on the hub cluster (default) or `hosted` inside the guest cluster. Rendered only when platform.type is `Agent`. |
| monitoring | object | `{}` | Control plane metrics. Off by default: the scheduler and the other control plane components run on the management cluster, so their metrics land in the hub's user workload monitoring, and a hosted cluster only needs them locally if something queries them from inside.  Setting metricsForwarding starts metrics-proxy and endpoint-resolver in the control plane and a metrics-forwarder in the hosted cluster. It needs OpenShift 4.22.8 or later and a remote write endpoint already configured at the management cluster level.  monitoring:   metricsSet: SRE   metricsForwarding:     mode: Forward     metricsSet: SRE |
| externalSecrets | list | `[]` | A list of ExternalSecret resources to create for this cluster. Each entry has a `name` (used for metadata.name) and a `spec` block passed through verbatim. spec.secretStoreRef defaults to the store defined in `secretStore` below when it is not supplied by the entry. |
| rootDiskEncryption | object | Off. | Root disk encryption for Agent pools (800-171 3.13.16): LUKS2 over RHCOS's root partition, unlocked at boot through Tang. Set `clevis` to Ignition's clevis stanza, verbatim, and every Agent pool gets a 98-root-luks-tang MachineConfig with it, as if each pool had written the block out itself. Set it where the Tang servers are known, in the hub-level values file. A pool opts out with `rootDiskEncryption: false`, and a pool that defines its own entry named 98-root-luks-tang keeps that one. Other platforms ignore it. It applies only at a node's first boot, like the entry it replaces, and changes to it roll a pool's nodes like any machineConfigs change.   rootDiskEncryption:     clevis:       tang:         - url: http://tang.example:80           thumbprint: ...       threshold: 1   # with several servers |
| nodePools | list | `[]` | A pool's `machineConfigs` are files for that pool's nodes only, for what depends on its hardware (NIC names, for example). Each entry becomes a MachineConfig in a ConfigMap named <cluster>-<pool>-<name>, added to the pool's config. Changing one rolls the pool's nodes.   machineConfigs:     - name: 80-eno2-never-default       files:         - path: /etc/NetworkManager/system-connections/eno2.nmconnection           mode: 0600           contents: |             ... A pool may also set `kubeletConfig`: KubeletConfig.spec.kubeletConfig fields for its nodes, for example   kubeletConfig:     podPidsLimit: 32768 Changing it rolls the pool's nodes, like a machineConfigs entry.  An entry may set `kernelArguments` instead of, or as well as, `files`, and `luks` and `filesystems` (Ignition's storage.luks and storage.filesystems, verbatim) to encrypt the root disk. Those apply only at a node's first boot: add them to a pool with no nodes, or replace the nodes, since an InPlace pool cannot change a disk.  KubeVirt pools take these too, for GPU VMs (all optional):   nodeSelector: {kubernetes.io/hostname: <node>}  # where the VMs may run   hostDevices:                                     # PCI devices passed through     - deviceName: nvidia.com/GH100_H100_SXM5_80GB  # a permittedHostDevices name       count: 4   qosClass: Guaranteed # host CPUs of the VM's own, with the static CPU                        # manager on the hypervisor node   rollingUpdate:       # HyperShift defaults to maxSurge 1, maxUnavailable 0:     maxSurge: 0        # a replacement VM wanting GPUs that the old VM still     maxUnavailable: 1  # holds never starts. Each upgrade is then downtime.   nodeDrainTimeout: 10m # with one node, pods guarded by a disruption budget                         # have nowhere to go and the old node never drains.                         # After this long the node is removed anyway.   hugepages: 1Gi       # back the VM's memory with hugepages of this size,                        # which the hypervisor's nodes must have reserved.                        # Set through HyperShift's kubevirt-vm-jsonpatch                        # annotation, as NodePool has no field for it.                        # Changing it replaces the VMs.   evictionStrategy: None # what a drain of the hypervisor node does to the                        # VM. HyperShift sets External, which leaves the                        # eviction to CAPK; for a VM that can't live-migrate                        # (GPUs passed through) on a separate infra cluster                        # CAPK fails and the drain never ends (MOC-issues                        # #826). None lets the drain shut the VM down, and                        # KubeVirt starts it again on another node. Set                        # through the same annotation; changing it replaces                        # the VMs. On jetty's H100s (2026-11-02), pods in a Guaranteed VM matched bare metal. The hypervisor needs KubeVirt's maxHotplugRatio at 1 for VMs over 63 vCPUs: at the default 4, QEMU refuses to pass GPUs to them. |
| nodePoolConfig | list | `[]` | ConfigMaps (by name, in this namespace) for NodePool.spec.config on every NodePool, ahead of each pool's own `config` list. Each holds one of MachineConfig, KubeletConfig, ContainerRuntimeConfig, ImageContentSourcePolicy or ClusterImagePolicy under the key `config`. Changing the list, or a referenced ConfigMap, rolls the pool's nodes. Example: [compliance-node-hardening] from the compliance-node-hardening chart. |
| imageConfig | object | `{}` | spec.configuration.image, e.g.   {registrySources: {allowedRegistries: [...]}, allowedRegistriesForImport: [...]} |
| clusterLabels | object | `{}` | Map of cluster labels to values that will be applied to the ManagedCluster resource for this cluster. |
| kubeAPIServerDNSName | string | `""` | External DNS name for the hosted cluster's API server. Used for the serving certificate, named certificate, and generated DNS record. When empty, defaults to `api-external-<clusterName>.<hcpExternalDomain>`. |
| services | object | `{}` | Overrides for the services HyperShift publishes for the cluster, keyed by `APIServer`, `Ignition`, `Konnectivity`, `OAuthServer`, or `OIDC`. Each entry can set `hostname` and `servicePublishingStrategy`; `APIServer` also accepts `ipAddress` (a pinned MetalLB address) and `externalIpAddress` for generated DNS records. Unset services use the defaults in charts/hosted-cluster/templates/_helpers.tpl. |
| issuerURL | string | `""` | OIDC issuer URL written to spec.issuerURL; it must host the cluster's OIDC discovery document and JWKS. Defaults to the shared S3 bucket at `https://oac-clusters-oidc.s3.us-east-1.amazonaws.com/<clusterName>`. |

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"clusters"` | Namespace where the hosted-cluster resources are created. |

### Hosted cluster

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| hostedCluster | object | See the individual settings below. | Settings for hosted cluster. |
| hostedCluster.labels | object | `{}` | Labels applied to hosted cluster. |
| hostedCluster.annotations | object | `{}` | Annotations applied to hosted cluster. |

### Release

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| release | object | See the individual settings below. | Settings for release. |
| release.channel | string | `""` | Update channel for release. |
| release.image | string | `""` | Container image for release. |

### Platform

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| platform | object | See the individual settings below. | Settings for platform. |
| platform.type | string | `"Agent"` | "Agent" for bare-metal clusters, "KubeVirt" for virtualized clusters. |
| platform.agent | object | See the individual settings below. | Settings for agent. |
| platform.agent.namespace | string | `"hardware-inventory"` | Namespace where the hosted-cluster resources are created. |

### Etcd

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| etcd | object | See the individual settings below. | Settings for etcd. |
| etcd.storageSize | string | `"8Gi"` | Size of the persistent volume backing the managed etcd in the hosted control plane, e.g. `8Gi`. |
| etcd.storageClassName | string | `"lvms-vg0"` | StorageClass used for etcd persistent storage. |

### Networking

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| networking | object | See the individual settings below. | Settings for networking. |
| networking.clusterNetwork | list | See the individual settings below. | Settings for cluster network. |
| networking.networkType | string | `"OVNKubernetes"` | Cluster network plugin for the hosted cluster, written to spec.networking.networkType. Defaults to `OVNKubernetes`. |
| networking.serviceNetwork | list | See the individual settings below. | Settings for service network. |

### Oauth

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| oauth | object | See the individual settings below. | Settings for oauth. |
| oauth.identityProviders | list | `[]` | A list of identity providers rendered verbatim into spec.configuration.oauth.identityProviders on the HostedCluster. Takes precedence over mocsso below when non-empty; use it for non-standard or multiple identity providers. |
| oauth.mocsso | object | See the individual settings below. | Convenience for the common case: a single MOC SSO (Keycloak) OpenID identity provider plus its matching ExternalSecret, synthesized from just clientID. |
| oauth.mocsso.enabled | bool | `false` | Whether mocsso is enabled. |
| oauth.mocsso.clientID | string | `""` | defaults to clusterName |
| oauth.mocsso.name | string | `"mocsso"` | Name of mocsso. |
| oauth.mocsso.mappingMethod | string | `"claim"` | OAuth claim mapping method: claim or lookup. |
| oauth.mocsso.secretName | string | `""` | defaults to "<clientID>-keycloak-client-secret" |
| oauth.mocsso.issuer | string | `"https://sso.massopen.cloud/realms/moc"` | Certificate issuer used for mocsso. |
| oauth.tokenConfig | object | `{}` | Rendered verbatim into spec.configuration.oauth.tokenConfig, e.g. {accessTokenMaxAgeSeconds: 86400, accessTokenInactivityTimeout: 10m0s}. |

### Push secrets

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| pushSecrets | object | See the individual settings below. | Settings for push secrets. |
| pushSecrets.kubeadmin_kubeconfig | object | See the individual settings below. | Settings for kubeadmin kubeconfig. |
| pushSecrets.kubeadmin_kubeconfig.enabled | bool | `true` | Whether kubeadmin kubeconfig is enabled. |
| pushSecrets.kubeadmin_password | object | See the individual settings below. | This is disabled by default because the corresponding secrets gets deleted as soon as you configure an oauth provider. |
| pushSecrets.kubeadmin_password.enabled | bool | `false` | Whether kubeadmin password is enabled. |
| pushSecrets.etcd | object | See the individual settings below. | Settings for etcd. |
| pushSecrets.etcd.enabled | bool | `true` | Whether etcd is enabled. |

### Api server

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| apiServer | object | See the individual settings below. | Hosted control plane settings that a standalone cluster keeps in its APIServer and Image config objects. Inside a hosted cluster those objects are reconciled from here and cannot be changed in place. |
| apiServer.audit | object | `{}` | spec.configuration.apiServer.audit, e.g.   {profile: WriteRequestBodies, customRules: [{group: ..., profile: Default}]} |

### Ssh key

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| sshKey | object | See the individual settings below. | Settings for ssh key. |
| sshKey.name | string | `"oac-ssh-key"` | Name of ssh key. |

### Pull secret

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| pullSecret | object | See the individual settings below. | Settings for pull secret. |
| pullSecret.name | string | `"pull-secret"` | Name of pull secret. |

### Certificate

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| certificate | object | See the individual settings below. | Settings for certificate. |
| certificate.issuer | string | `"letsencrypt-prod-dns01"` | Certificate issuer used for certificate. |
| certificate.issuerKind | string | `"ClusterIssuer"` | cert-manager issuer kind for the API server serving certificate: `ClusterIssuer` (default) or a namespaced `Issuer`. Must match the kind of `certificate.issuer`. |
| certificate.duration | string | `"2160h"` | Requested lifetime for certificate. |
| certificate.renewBefore | string | `"360h"` | How long before expiry certificate is renewed. |

### Ingress

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| ingress | object | See the individual settings below. | Settings for ingress. |
| ingress.type | string | `"LoadBalancerService"` | LoadBalancerService (default) gives the cluster its own ingress. Set to NodePortService for a KubeVirt cluster that should reuse its hypervisor's router instead; the hypervisor must allow wildcard routes, the cluster must not get the feature-metallb label, and ipAddress below must be the hypervisor's ingress VIP, or the apps wildcard gets no DNS record. |
| ingress.scope | string | `"External"` | Load balancer scope for the guest ingress on the Agent platform: `External` (default) or `Internal`. Ignored for KubeVirt. |
| ingress.dnsManagementPolicy | string | `"Unmanaged"` | Whether the ingress operator manages DNS for its load balancer: `Unmanaged` (default) or `Managed`. The chart publishes the wildcard record itself when dns.autoGenerate is true. Agent platform only. |
| ingress.externalIpAddress | string | `""` | Externally reachable IP for the guest cluster's ingress wildcard record (*.apps.<clusterName>.<baseDomain>). Typically the firewall IP that NATs :80/:443 to the guest router's LoadBalancer. When dns.autoGenerate is on and this (or ipAddress) is set, the chart publishes the wildcard DNS record. |
| ingress.ipAddress | string | `""` | Internal-only fallback target for the ingress wildcard, used when there is no externalIpAddress (e.g. baseDomain is an internally-resolved zone). This does NOT pin the guest router's LoadBalancer IP -- that is MetalLB config on the hosted cluster itself. |
| ingress.hostname | string | `""` | Optional override for the wildcard hostname; defaults to *.apps.<clusterName>.<baseDomain>. |

### Dns

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| dns | object | See the individual settings below. | Settings for dns. |
| dns.enabled | bool | `false` | Whether dns is enabled. |
| dns.autoGenerate | bool | `false` | Generate external-dns records for the API server (internal and external names) and the ingress wildcard from the addresses configured in `services.APIServer` and `ingress`. Requires `dns.enabled`. |
| dns.records | list | `[]` | Additional DNS records published through external-dns. Each entry needs `name` and `hostname` plus exactly one of `target` or `targets`; the chart renders an ExternalName Service annotated for external-dns. Requires `dns.enabled`. |

### Secret store

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| secretStore | object | See the individual settings below. | Settings for secret store. |
| secretStore.name | string | `"aws-secrets-manager"` | Name of secret store. |
| secretStore.kind | string | `"ClusterSecretStore"` | Kind of the default secret store used by ExternalSecrets created by the chart: `ClusterSecretStore` (default) or `SecretStore`. An entry's `spec.secretStoreRef` overrides it. |
