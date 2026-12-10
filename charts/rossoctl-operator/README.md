<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# rossoctl-operator

Install the Rossoctl agent operator (AgentRuntime, AgentCard, AuthorizationPolicy)

The operator subchart renders everything into .Release.Namespace, which ArgoCD
takes from the Application's destination namespace. Keep this in sync with the
destination namespace set by the rossoctl-clusters ApplicationSet.

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"rossoctl-system"` | Namespace where the rossoctl-operator resources are created. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| agentNamespaces | list | `[]` | Extra namespaces whose service accounts may use the rossoctl-authbridge SCC. Normally left empty: the operator creates a RoleBinding in each agent namespace it reconciles, so a group entry is only needed to pre-authorise a namespace before the operator has seen it. |

### Operator chart

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| operator-chart | object | See the individual settings below. | Settings for operator chart. |
| operator-chart.fullnameOverride | string | `"rossoctl-operator"` | Without this the webhook Service is named after the ArgoCD Application (<cluster>-rossoctl-operator-operator-chart-webhook-service), which blows past the 63-character Service name limit. |
| operator-chart.controllerManager | object | See the individual settings below. | Settings for controller manager. |
| operator-chart.controllerManager.container | object | See the individual settings below. | Settings for container. |
| operator-chart.controllerManager.container.image | object | See the individual settings below. | Settings for image. |
| operator-chart.controllerManager.container.image.tag | string | `"0.4.0-alpha.1"` | The subchart defaults the tag to "" and renders an image reference ending in ":", so the tag has to be set here. It tracks the chart version in Chart.yaml. |
| operator-chart.controllerManager.container.args | list | `["--leader-elect","--metrics-bind-address=:8443","--health-probe-bind-address=:8081","--webhook-cert-path=/tmp/k8s-webhook-server/serving-certs","--config-path=/etc/rossoctl/config.yaml","--feature-gates-path=/etc/rossoctl/feature-gates/feature-gates.yaml"]` | Upstream's default args with client registration removed: the client registration flag --enable-client-registration=true is dropped because client registration talks to Keycloak, which we do not install. |
| operator-chart.authbridgeConfig | object | See the individual settings below. | Without Keycloak there are no credentials to write, and the reconciler would otherwise block agent namespaces waiting for a secret that never appears. |
| operator-chart.authbridgeConfig.enabled | bool | `false` | Whether authbridge config is enabled. |
| operator-chart.certmanager | object | See the individual settings below. | Webhook and metrics serving certificates come from a self-signed cert-manager Issuer the subchart creates. cert-manager is already installed on every managed cluster by the cert-manager chart. |
| operator-chart.certmanager.enable | bool | `true` | Whether certmanager is enabled. |
| operator-chart.spiffe | object | See the individual settings below. | Everything below needs SPIRE (zero-trust workload identity manager), which we do not install. mtlsMode: disabled on an AgentRuntime is the matching per-workload posture. |
| operator-chart.spiffe.enabled | bool | `false` | Whether spiffe is enabled. |
| operator-chart.verifiedFetch | object | See the individual settings below. | Settings for verified fetch. |
| operator-chart.verifiedFetch.enabled | bool | `false` | Whether verified fetch is enabled. |
| operator-chart.signatureVerification | object | See the individual settings below. | Settings for signature verification. |
| operator-chart.signatureVerification.enabled | bool | `false` | Whether signature verification is enabled. |
| operator-chart.kuadrant | object | See the individual settings below. | Operands for components we do not run. |
| operator-chart.kuadrant.enable | bool | `false` | Whether kuadrant is enabled. |
| operator-chart.mlflow | object | See the individual settings below. | Settings for mlflow. |
| operator-chart.mlflow.enable | bool | `false` | Whether mlflow is enabled. |
| operator-chart.otelBootstrap | object | See the individual settings below. | Settings for otel bootstrap. |
| operator-chart.otelBootstrap.enable | bool | `false` | Whether otel bootstrap is enabled. |
| operator-chart.prometheus | object | See the individual settings below. | Metrics are served over TLS on :8443; scraping them needs a ServiceMonitor, which only exists once user workload monitoring is pointed at this namespace. |
| operator-chart.prometheus.enable | bool | `false` | Whether prometheus is enabled. |
