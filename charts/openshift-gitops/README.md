<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# openshift-gitops

OpenShift GitOps operator and ArgoCD instance

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"openshift-operators"` | Namespace where the openshift-gitops resources are created. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"latest"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"openshift-gitops-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Application set

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| applicationSet | object | See the individual settings below. | Settings for application set. |
| applicationSet.resources | object | See the individual settings below. | Resource requests and limits for application set. |
| applicationSet.resources.limits | object | See the individual settings below. | Resource limits for application set. |
| applicationSet.resources.limits.cpu | string | `"2"` | CPU limit for application set. |
| applicationSet.resources.limits.memory | string | `"1Gi"` | Memory limit for application set. |
| applicationSet.resources.requests | object | See the individual settings below. | Resource requests for application set. |
| applicationSet.resources.requests.cpu | string | `"250m"` | CPU request for application set. |
| applicationSet.resources.requests.memory | string | `"512Mi"` | Memory request for application set. |

### Controller

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| controller | object | See the individual settings below. | Settings for controller. |
| controller.resources | object | See the individual settings below. | Resource requests and limits for controller. |
| controller.resources.limits | object | See the individual settings below. | Resource limits for controller. |
| controller.resources.limits.cpu | string | `"2"` | CPU limit for controller. |
| controller.resources.limits.memory | string | `"2Gi"` | Memory limit for controller. |
| controller.resources.requests | object | See the individual settings below. | Resource requests for controller. |
| controller.resources.requests.cpu | string | `"250m"` | CPU request for controller. |
| controller.resources.requests.memory | string | `"1Gi"` | Memory request for controller. |

### Redis

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| redis | object | See the individual settings below. | Settings for redis. |
| redis.resources | object | See the individual settings below. | Resource requests and limits for redis. |
| redis.resources.limits | object | See the individual settings below. | Resource limits for redis. |
| redis.resources.limits.cpu | string | `"500m"` | CPU limit for redis. |
| redis.resources.limits.memory | string | `"256Mi"` | Memory limit for redis. |
| redis.resources.requests | object | See the individual settings below. | Resource requests for redis. |
| redis.resources.requests.cpu | string | `"250m"` | CPU request for redis. |
| redis.resources.requests.memory | string | `"128Mi"` | Memory request for redis. |

### Repo

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| repo | object | See the individual settings below. | Settings for repo. |
| repo.resources | object | See the individual settings below. | Resource requests and limits for repo. |
| repo.resources.limits | object | See the individual settings below. | Resource limits for repo. |
| repo.resources.limits.cpu | string | `"1"` | CPU limit for repo. |
| repo.resources.limits.memory | string | `"1Gi"` | Memory limit for repo. |
| repo.resources.requests | object | See the individual settings below. | Resource requests for repo. |
| repo.resources.requests.cpu | string | `"250m"` | CPU request for repo. |
| repo.resources.requests.memory | string | `"256Mi"` | Memory request for repo. |

### Server

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| server | object | See the individual settings below. | Settings for server. |
| server.resources | object | See the individual settings below. | Resource requests and limits for server. |
| server.resources.limits | object | See the individual settings below. | Resource limits for server. |
| server.resources.limits.cpu | string | `"500m"` | CPU limit for server. |
| server.resources.limits.memory | string | `"256Mi"` | Memory limit for server. |
| server.resources.requests | object | See the individual settings below. | Resource requests for server. |
| server.resources.requests.cpu | string | `"125m"` | CPU request for server. |
| server.resources.requests.memory | string | `"128Mi"` | Memory request for server. |

### Dex

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| dex | object | See the individual settings below. | Settings for dex. |
| dex.resources | object | See the individual settings below. | Resource requests and limits for dex. |
| dex.resources.limits | object | See the individual settings below. | Resource limits for dex. |
| dex.resources.limits.cpu | string | `"500m"` | CPU limit for dex. |
| dex.resources.limits.memory | string | `"256Mi"` | Memory limit for dex. |
| dex.resources.requests | object | See the individual settings below. | Resource requests for dex. |
| dex.resources.requests.cpu | string | `"250m"` | CPU request for dex. |
| dex.resources.requests.memory | string | `"128Mi"` | Memory request for dex. |
