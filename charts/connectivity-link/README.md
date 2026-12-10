<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# connectivity-link

Install Red Hat Connectivity Link (Kuadrant) and ClusterIP gateways behind the cluster's router

Red Hat Connectivity Link: the Kuadrant operator, which pulls in Authorino
(auth), Limitador (rate limits) and the DNS operator as OLM dependencies. All
four are flagged FIPS-compliant in redhat-operators; the community Kuadrant
and Limitador packages are not, so the source must stay redhat-operators.

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"kuadrant-system"` | Namespace where the connectivity-link resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `false` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"rhcl-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Gateway class

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| gatewayClass | object | See the individual settings below. | OpenShift's own Gateway API implementation. Creating this GatewayClass makes the ingress operator install istiod into openshift-ingress (no Service Mesh subscription needed), which Kuadrant uses as its gateway provider. |
| gatewayClass.create | bool | `true` | Whether to create gateway class. |
| gatewayClass.name | string | `"openshift-default"` | Name of gateway class. |

### Kuadrant

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| kuadrant | object | See the individual settings below. | The Kuadrant instance, which starts Authorino and Limitador. |
| kuadrant.name | string | `"kuadrant"` | Name of kuadrant. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| gateways | list | `[]` | Gateways to put behind the cluster's existing router: each gets a ClusterIP Service (no new IP, NodePort or DNS) and a reencrypt Route for its hostname. A reencrypt Route, unlike passthrough, lets the router add the client's address in X-Forwarded-For, so per-client rate limits work.    - name: api-gw                 # Gateway name     namespace: my-project        # HTTPRoutes there can attach     createNamespace: true        # omit if something else owns the namespace     hostname: api.apps.<cluster>.<baseDomain>   # under the router's wildcard |
| authPolicies | list | `[]` | Authentication and authorization at the gateway. Authorino checks the request before it reaches an application, so an application behind the gateway does not implement its own login.  enforcement defaults to "overrides", which a route-level policy cannot replace. Use "defaults" only where a tenant is meant to be able to swap it.  authPolicies:   - name: oac-gateway-sso     namespace: oac-gateway     targetRef:       kind: Gateway       name: oac-gateway     authentication:       moc-sso:         jwt:           # Exactly the iss claim of the tokens, not the discovery URL.           issuerUrl: https://keycloak.apps.<hub>.<baseDomain>/realms/moc     authorization:       in-a-group:         patternMatching:           patterns:             - selector: auth.identity.groups               operator: incl               value: open-accelerator-admins |
| rateLimitPolicies | list | `[]` | Rate limits. A limit without counters is a total for the whole target; add a counter expression for a per-client limit. See the notes in templates/ratelimitpolicies.yaml -- in particular that Limitador counts in memory, so more than one replica multiplies every limit.  rateLimitPolicies:   - name: oac-gateway-default     namespace: oac-gateway     targetRef:       kind: Gateway       name: oac-gateway     limits:       per-client:         rates:           - limit: 300             window: 1m         counters:           - expression: request.headers["x-forwarded-for"] |
