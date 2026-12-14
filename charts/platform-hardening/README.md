<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# platform-hardening

Registry allowlist and system use notice

Registry allowlist: closes ocp4 allowed-registries,
allowed-registries-for-import and reject-unsigned-images-by-default.
The last one only checks that policy.json defaults to reject; pulls are
restricted by REGISTRY, not verified by signature (outside the release
payload). Say so in the SSP.
There is no default list on purpose. A registry missing from it means
ImagePullBackOff on the next pull, so build the list from an inventory of
every image reference on the cluster. Running pods are not enough: also
check scaled-down workloads, CronJobs, CatalogSources, CSV relatedImages,
ImageStreams and BuildConfig bases.
Hosted clusters: leave this off. Their image config is
HostedCluster.spec.configuration.image on the hub (hosted-cluster chart).

## Values

### Image config

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| imageConfig | object | See the individual settings below. | Settings for image config. |
| imageConfig.enabled | bool | `false` | Whether image config is enabled. |
| imageConfig.allowedRegistries | list | `[]` | Registries permitted by the cluster Image config's registrySources.allowedRegistries. When non-empty, every other registry is blocked, so include all registries the cluster pulls from. |
| imageConfig.allowedRegistriesForImport | list | `[]` | Registries permitted for ImageStream imports (spec.registrySources.allowedRegistriesForImport). Leave empty to allow the OpenShift default set. |
| imageConfig.samplesRegistry | string | `""` | With samplesRegistry empty, the samples operator creates imagestreams only if allowedRegistries holds both registry.redhat.io and a bare quay.io; otherwise openshift-samples goes Degraded (GlobalImageStreamConfigRegistryMismatch). Naming a listed registry here passes that check without allowing all of quay.io. The operator then rewrites every sample pull spec from docker.io, registry.redhat.io, registry.access.redhat.com and quay.io to it. Applies whether or not this chart manages the list: a hosted cluster's list is on its HostedCluster, and its samples operator needs this too. |

### Api server audit

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| apiServerAudit | object | See the individual settings below. | API server audit profile (800-53 AU-2, AU-3, AU-12): closes audit-profile-set. WriteRequestBodies logs the request and response of every write, except for Secrets, service account tokens, token reviews, OAuth clients, routes and MachineConfigs, which stay at Metadata (OpenShift's policy, checked on nist-dev-infra 2026-10-26). Secret values stay out of the log; the bodies of other writes, ConfigMaps included, do not. Changing it rolls the kube-apiservers, one control-plane node at a time.  Hosted clusters: leave this off. Their audit profile is HostedCluster.spec.configuration.apiServer.audit on the hub. |
| apiServerAudit.enabled | bool | `false` | Whether api server audit is enabled. |
| apiServerAudit.profile | string | `"WriteRequestBodies"` | Audit profile written to the cluster APIServer spec.audit.profile: `Default`, `WriteRequestBodies`, or `AllRequestBodies`. `WriteRequestBodies` logs write request and response bodies except for sensitive resources. |

### Api server encryption

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| apiServerEncryption | object | See the individual settings below. | Encryption of Secrets, ConfigMaps, Routes and OAuth tokens in etcd (800-53 SC-28): closes api-server-encryption-provider-cipher. aescbc, as the hosted clusters use. Disk encryption covers a disk taken out of the node; this covers etcd data that leaves the node without its keys, such as an etcdctl snapshot or a copy of the member directory. It does not cover etcd-backup's backups, which hold the keys (static_kuberesources). Turning it on makes the API servers rewrite those resources, which takes a while; this shows progress:   oc get openshiftapiserver cluster -o jsonpath='{.status.conditions[?(@.type=="Encrypted")].message}' Turned off, they decrypt everything again.  Hosted clusters: leave this off. Theirs is HostedCluster.spec.secretEncryption on the hub. |
| apiServerEncryption.enabled | bool | `false` | Whether api server encryption is enabled. |
| apiServerEncryption.type | string | `"aescbc"` | Encryption type for etcd resources; aescbc, as the hosted clusters use. |

### System use notice

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| systemUseNotice | object | See the individual settings below. | System use notification (800-53 AC-8): closes banner-or-login-template-set and openshift-motd-exists. The wording must come from the organisation's legal or compliance office and match every other login point; there is no default. The check looks for a ConsoleNotification with exactly this name, so do not rename it. |
| systemUseNotice.enabled | bool | `false` | Whether system use notice is enabled. |
| systemUseNotice.bannerName | string | `"classification-banner"` | Name of the ConsoleNotification holding the login banner. The compliance check looks for this exact name, so change it only if the check is updated. |
| systemUseNotice.banner | string | `""` | One line, shown at the top of the console. |
| systemUseNotice.color | string | `"#ffffff"` | Banner text color, as a CSS color, e.g. `#ffffff`. |
| systemUseNotice.backgroundColor | string | `"#8a1c1c"` | Banner background color, as a CSS color, e.g. `#8a1c1c`. |
| systemUseNotice.motd | string | `""` | Full text, shown by `oc login`. |

### Route annotations

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| routeAnnotations | object | See the individual settings below. | Route annotations (800-53 SC-5, SC-7): close ocp4 routes-rate-limit and, where set, route-ip-whitelist, on every route outside openshift-* and kube-*. Operators own most such routes (HyperShift, ACS, multicluster-engine), so instead of Route manifests these are ACM policies that merge the annotations in (musthave) and put them back if an operator drops them. Replaces route-rate-limits.sh. Hub only: enable it in the hub's values and list the managed clusters by name.  The rate limits are per source IP, TCP-level, so they also work on passthrough routes. An allowlist needs the source ranges people reach the cluster from; a wrong one locks everyone out, so it is per cluster.  "Source ranges" means the addresses haproxy sees on the connection, which are not the networks the route's address belongs to. Two are easy to miss:    - the WireGuard VPN client pool (10.208.0.0/23, oac-infra     docs/vpn-access.md). A laptop on the VPN reaches an ingress VIP on     10.20.0.0/16 but arrives from 10.208.0.x, so an allowlist of     10.20.0.0/16 alone rejects every human.   - the cluster's own pod network. A pod that uses a route's public     hostname -- Tekton Chains signing to the Fulcio route, say -- goes out     to the ingress VIP and arrives with its pod IP, not a node IP.  haproxy rejects a blocked connection after the TLS handshake and without a response, so the symptom is an empty reply or a client-side EOF rather than a 403, and it looks like the backend is broken. |
| routeAnnotations.enabled | bool | `false` | Routes generated from an Ingress are annotated through their Ingress, not directly: OpenShift's ingress-to-route-controller keeps such a route's annotations equal to the Ingress's, so a policy cannot hold anything else on the route itself. Ingresses outside openshift-* and kube-* are therefore covered too, whether or not they generate a route today. |
| routeAnnotations.policyNamespace | string | `"open-cluster-management-global-set"` | A namespace with a ManagedClusterSetBinding for clusterSet. ACM makes open-cluster-management-global-set with one for global. |
| routeAnnotations.clusterSet | string | `"global"` | ACM ManagedClusterSet the cluster belongs to. |
| routeAnnotations.rateLimit | object | See the individual settings below. | Settings for rate limit. |
| routeAnnotations.rateLimit.clusters | list | `[]` | Names of ACM managed clusters that receive the route rate-limit policy. Empty disables that policy even when routeAnnotations.enabled is true. |
| routeAnnotations.rateLimit.concurrentTcp | int | `100` | Maximum concurrent TCP connections per source IP on annotated routes (haproxy.router.openshift.io/rate-limit-connections.concurrent-tcp). |
| routeAnnotations.rateLimit.rateTcp | int | `100` | Maximum new TCP connections per second per source IP on annotated routes (haproxy.router.openshift.io/rate-limit-connections.rate-tcp). |
| routeAnnotations.ipAllowlists | object | `{}` | Named groups, each a policy route-allowlist-<group>. ACM limits the policy namespace plus name to 62 characters, so keep the group short.   ipAllowlists:     vpn:       clusters: [compliant-dev-workload0]       # space-separated: management networks, the VPN client pool, and       # the cluster's pod network       cidrs: 10.20.0.0/16 10.208.0.0/23 10.132.0.0/14 |

### OLM

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| olm | object | See the individual settings below. | Settings for olm. |
| olm.disableCopiedCSVs | bool | `false` | Stop OLM copying every all-namespaces operator's ClusterServiceVersion into every namespace. On compliant-dev-infra (OCP 4.22.22) OLM rewrote each unchanged copy, spec and status, many times a minute: about 61 writes/s on compliant-dev-workload0 and 15/s on the hub. Under the WriteRequestBodies audit profile every one logged the full CSV, which made up most of the API audit volume and pushed the log collectors past Loki's ingestion limit until they crashed (MOC-issues #880). Turning copies off removes them and the writes; the operators still serve every namespace, but tenant projects no longer list them under Installed Operators. |
| olm.roleAggregation | object | See the individual settings below. | Settings for roleAggregation. |
| olm.roleAggregation.disable | bool | `false` | Stop OLM aggregating every installed operator's APIs into the default admin, edit and view ClusterRoles, except the APIs in enableAPIs. Under OLMv0 the ACS operator's SecuredCluster and Central roles aggregate into edit and admin (RHSB-2026-022). From 5.0.2 the ACS operator checks that on the first reconcile of each SecuredCluster and marks it tainted (Tainted=True, UnsafeRBAC) if the default edit or admin ClusterRole can create one, so a new registration is refused until this is on and the SecuredCluster is deleted and recreated. The rhacs chart's admission policy is a second layer, not a substitute: the operator reads the ClusterRoles, not the policy. Needs an OLMConfig that declares roleAggregation: OpenShift 5.0 has it, the 4.22.22, 4.22.24 and 4.22.25 payloads do not, and on them the apply fails with "field not declared". Leave it off there. |
| olm.roleAggregation.enableAPIs | list | Every operator API aggregated on our clusters on 2026-12-14, except platform.stackrox.io. | APIs that stay aggregated when disable is true, each a group and a kind. An operator installed later is not on the list, so its APIs stop reaching edit, admin and view until it is added here. |
