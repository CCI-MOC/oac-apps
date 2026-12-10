<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# user-projects

Manage user projects

## Values

### Default quota

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| defaultQuota | object | See the individual settings below. | Settings for default quota. |
| defaultQuota.hard | object | See the individual settings below. | Settings for hard. |
| defaultQuota.hard.pods | string | `"20"` | Maximum number of pods per project namespace (ResourceQuota hard.pods). |
| defaultQuota.hard."requests.cpu" | string | `"10"` | CPU request for hard. |
| defaultQuota.hard."requests.memory" | string | `"10Gi"` | Memory request for hard. |
| defaultQuota.hard."limits.cpu" | string | `"20"` | CPU limit for hard. |
| defaultQuota.hard."limits.memory" | string | `"40Gi"` | Memory limit for hard. |
| defaultQuota.hard."requests.storage" | string | `"100Gi"` | Total storage that PVCs in a project namespace may request (requests.storage). |
| defaultQuota.hard."requests.nvidia.com/gpu" | string | `"0"` | Maximum NVIDIA GPUs pods may request in a project namespace (requests.nvidia.com/gpu). Default 0 blocks GPUs unless the project overrides the quota. |
| defaultQuota.hard.persistentvolumeclaims | string | `"20"` | Maximum number of PersistentVolumeClaims per project namespace. |

### Default limit range

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| defaultLimitRange | object | See the individual settings below. | Settings for default limit range. |
| defaultLimitRange.limits | list | See the individual settings below. | Resource limits for default limit range. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| defaultNodeSelector | string | `""` | Node selector for every project that does not set its own, as comma-separated key=value pairs ("massopen.cloud/general-purpose=true"). Equality only: openshift.io/node-selector does not take "!=", "in (...)" or a bare key, and a malformed value is accepted by the namespace and then rejects every pod in the project, so the template refuses one at render time (templates/namespace.yaml). Empty means projects are pinned to nothing and schedule anywhere, which is the behaviour before this setting existed.  Set it on a cluster whose nodes are not interchangeable. On a cluster with tenant GPU nodes, a project that asks for nothing otherwise lands on one of them next to the tenant that was promised it (MOC-issues #814). Where every worker is a GPU node there is nothing to fall back to, so the useful value is one no node carries: unpinned projects then stay Pending and someone has to decide where they belong, rather than landing in a tenant's lap.  Per project, `nodeSelector` overrides this, and `nodeSelector: ""` opts out of it entirely. Both apply to pods created afterwards, so neither moves anything already running. |
| groups | list | `[]` | groups is an optional list of groups to create on the target cluster. In general this isn't necessary because we manage groups in keycloak (or github). |
| projects | list | `[]` | projects is a list of projects to create. Each project must list at least one entry under `groups`; each entry becomes a RoleBinding of `role` (a ClusterRole such as edit or view) to the named group in project-<name>. A group entry without `name` defaults to project-<project_name>-<role>. |

### Default grafana

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| defaultGrafana | object | See the individual settings below. | grafana.enabled above is per project, off by default. This Grafana stores nothing, it reads thanos-querier, so the project inherits the cluster's retention. Its panels render even where that is the age of the pod, so check platform.enabled before promising anyone fifteen days.  Dashboards are read only here and come from git. Editing them in the GUI was dropped in MOC-issues#685, so there is no volume and no Editor role. |
| defaultGrafana.image | string | `"docker.io/grafana/grafana:11.3.0"` | The Grafana image. This chart deploys Grafana itself and sets it up from files at startup, so any image with Grafana's usual paths works. This is the one the grafana-operator used to run. A compliant cluster sets the UBI image with RHEL's Grafana package instead (FIPS crypto through RHEL's OpenSSL). |
| defaultGrafana.oauthProxyImage | string | `"registry.redhat.io/openshift4/ose-oauth-proxy-rhel9:v4.21"` | The image the console itself uses for authenticating routes. Matches the cluster version rather than trailing it: v4.14 was in here by mistake and nothing depended on it. The three files this chart relies on, oauthproxy.go, options.go and providers/openshift/provider.go, are byte identical between the release-4.14 and release-4.21 branches, so the bump changes no behaviour. |
| defaultGrafana.resources | object | See the individual settings below. | Grafana itself. A container without resources gets the project LimitRange defaults, 1 CPU and 2Gi. |
| defaultGrafana.resources.requests | object | See the individual settings below. | Resource requests for default grafana. |
| defaultGrafana.resources.requests.cpu | string | `"100m"` | CPU request for default grafana. |
| defaultGrafana.resources.requests.memory | string | `"256Mi"` | Memory request for default grafana. |
| defaultGrafana.resources.limits | object | See the individual settings below. | Resource limits for default grafana. |
| defaultGrafana.resources.limits.cpu | string | `"500m"` | CPU limit for default grafana. |
| defaultGrafana.resources.limits.memory | string | `"512Mi"` | Memory limit for default grafana. |
| defaultGrafana.proxyResources | object | See the individual settings below. | The oauth-proxy sidecar, which needs its own entry: a container without resources gets the project LimitRange defaults, 1 CPU and 2Gi, and that is far more of the quota than a proxy should cost. |
| defaultGrafana.proxyResources.requests | object | See the individual settings below. | Resource requests for default grafana. |
| defaultGrafana.proxyResources.requests.cpu | string | `"50m"` | CPU request for default grafana. |
| defaultGrafana.proxyResources.requests.memory | string | `"64Mi"` | Memory request for default grafana. |
| defaultGrafana.proxyResources.limits | object | See the individual settings below. | Resource limits for default grafana. |
| defaultGrafana.proxyResources.limits.cpu | string | `"200m"` | CPU limit for default grafana. |
| defaultGrafana.proxyResources.limits.memory | string | `"256Mi"` | Memory limit for default grafana. |
