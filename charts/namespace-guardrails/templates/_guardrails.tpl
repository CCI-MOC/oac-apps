{{- /*
Default-deny NetworkPolicies and object-count quotas for the namespaces a
chart owns: namespaces that are not tenant projects and not openshift-
or kube- ones, such as the operators and agents we add. Tenant projects are
covered by user-projects and restrict-tenant-networks.

Closes ocp4-moderate configure-network-policies-namespaces and
resource-requests-quota (800-53 SC-7, SC-7(5), SC-6, CM-6). The checks
pass on ANY policy or quota existing; write these from observed traffic,
not to satisfy the check.

A chart lists this one as a dependency, includes "namespace-guardrails.render"
with its root context, and takes .Values.guardrails: a map of namespace to
settings, empty by default; a namespace set to null renders nothing.
Per namespace, every key is optional:
  quota:    ResourceQuota spec.hard. Object counts and storage only: a
            cpu/memory quota rejects pods that set no requests, which
            vendor operator pods often do.
  ingress:  default-deny ingress plus
              sameNamespace: true          pods in the namespace
              monitoringPorts: [...]       from either monitoring stack
              hostNetworkPorts: [...]      from host-network (API server webhooks)
              routerPorts: [...]           from the IngressController (Routes)
  egress:   default-deny egress plus
              apiAndDns: true              API server and DNS
              withApiAndDns: [...]         egress rules (to/ports) put in the same
                                           policy as the API and DNS allow, for
                                           traffic Argo needs at that moment
                                           (see the policy's comment)
              sameNamespace: true          pods in the namespace
  extraPolicies: list of {name, spec}, rendered verbatim.
Omit ingress or egress to leave that direction alone (for example where
an operator already ships ingress policies).
*/}}
{{- define "namespace-guardrails.render" -}}
{{- range $ns, $c := .Values.guardrails }}
{{- /* A namespace set to null renders nothing. */}}
{{- if $c }}
{{- with $c.quota }}
---
apiVersion: v1
kind: ResourceQuota
metadata:
  name: oac-objects
  namespace: {{ $ns }}
spec:
  hard:
    {{- toYaml . | nindent 4 }}
{{- end }}
{{- if hasKey $c "ingress" }}
{{- $i := $c.ingress | default dict }}
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-ingress
  namespace: {{ $ns }}
  annotations:
    # After the allow rules (wave 0): a deny applied first can cut off the
    # traffic Argo itself needs, such as ACM's cluster-proxy on a managed
    # cluster, and leave the sync unable to finish.
    argocd.argoproj.io/sync-wave: "1"
spec:
  podSelector: {}
  policyTypes: [Ingress]
{{- if $i.sameNamespace }}
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-same-namespace
  namespace: {{ $ns }}
spec:
  podSelector: {}
  policyTypes: [Ingress]
  ingress:
    - from:
        - podSelector: {}
{{- end }}
{{- with $i.monitoringPorts }}
---
# A namespace outside openshift-* is scraped by user-workload Prometheus in
# openshift-user-workload-monitoring, not by the platform stack in
# openshift-monitoring, and some namespaces are scraped by both. Selecting
# openshift-monitoring by name therefore misses the scraper that actually
# calls: the target times out rather than being refused, so it shows up as
# "context deadline exceeded" and not as a policy denial. OpenShift labels
# both monitoring namespaces network.openshift.io/policy-group=monitoring
# for exactly this, so one rule covers both tiers and keeps covering them if
# a third is ever added.
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-monitoring
  namespace: {{ $ns }}
spec:
  podSelector: {}
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              network.openshift.io/policy-group: monitoring
      ports:
        {{- range . }}
        - {port: {{ . }}, protocol: TCP}
        {{- end }}
{{- end }}
{{- with $i.hostNetworkPorts }}
---
# OVN-Kubernetes labels host-network traffic (the API server calling a
# webhook) with this namespace selector.
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-webhook-from-host-network
  namespace: {{ $ns }}
spec:
  podSelector: {}
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              policy-group.network.openshift.io/host-network: ""
      ports:
        {{- range . }}
        - {port: {{ . }}, protocol: TCP}
        {{- end }}
{{- end }}
{{- with $i.routerPorts }}
---
# A namespace with a Route needs the IngressController's traffic, and that
# traffic is not always attributed to openshift-ingress. The default
# IngressController on this fleet uses the HostNetwork publishing strategy,
# so its router pods are host-network and OVN-Kubernetes attributes them to
# the host-network policy group instead of to their namespace; a second
# controller for the hosted clusters' routes runs on the pod network and is
# attributed to openshift-ingress. Both are allowed here, so the policy is
# right under either strategy and survives one being changed.
#
# These are POD ports. The router connects to the Service's targetPort, not
# to its port, and a named targetPort resolves against the pod's container
# port.
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-ingress-from-router
  namespace: {{ $ns }}
spec:
  podSelector: {}
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              policy-group.network.openshift.io/host-network: ""
        - namespaceSelector:
            matchLabels:
              kubernetes.io/metadata.name: openshift-ingress
      ports:
        {{- range . }}
        - {port: {{ . }}, protocol: TCP}
        {{- end }}
{{- end }}
{{- end }}
{{- if hasKey $c "egress" }}
{{- $e := $c.egress | default dict }}
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-egress
  namespace: {{ $ns }}
  annotations:
    # After the allow rules (wave 0): a deny applied first can cut off the
    # traffic Argo itself needs, such as ACM's cluster-proxy on a managed
    # cluster, and leave the sync unable to finish.
    argocd.argoproj.io/sync-wave: "1"
spec:
  podSelector: {}
  policyTypes: [Egress]
{{- if $e.apiAndDns }}
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-egress-api-dns
  namespace: {{ $ns }}
  annotations:
    # Before every other policy (wave -1). Any Egress policy isolates the
    # namespace's pods, so an extra egress allow applied first cuts them off
    # from the API server and DNS; on a managed cluster that includes ACM's
    # cluster-proxy agent, Argo's only way in, and the sync cannot finish.
    # What that agent needs besides the API server, its tunnel to the hub,
    # goes in this same policy (withApiAndDns) and not in an extra policy
    # at wave 0: in the gap between the two the tunnel drops, Argo cannot
    # reach the cluster, and wave 0 never applies.
    argocd.argoproj.io/sync-wave: "-1"
spec:
  podSelector: {}
  policyTypes: [Egress]
  egress:
    {{- include "namespace-guardrails.apiAndDns" $ | nindent 4 }}
    {{- with $e.withApiAndDns }}
    {{- toYaml . | nindent 4 }}
    {{- end }}
{{- end }}
{{- if $e.sameNamespace }}
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-egress-same-namespace
  namespace: {{ $ns }}
spec:
  podSelector: {}
  policyTypes: [Egress]
  egress:
    - to:
        - podSelector: {}
{{- end }}
{{- end }}
{{- range $c.extraPolicies }}
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: {{ .name }}
  namespace: {{ $ns }}
spec:
  {{- toYaml .spec | nindent 2 }}
{{- end }}
{{- end }}
{{- end }}
{{- end -}}

{{- /*
Egress rules for the API server and cluster DNS. OVN-Kubernetes applies
egress policy after Service DNAT, so pods dialling the kubernetes Service
are matched on the API server's own port: 6443, on a hosted cluster too
(oc get endpoints kubernetes -n default).
*/}}
{{- define "namespace-guardrails.apiAndDns" -}}
- ports:
    - {protocol: TCP, port: 6443}
- ports:
    - {protocol: UDP, port: 53}
    - {protocol: TCP, port: 53}
- to:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: openshift-dns
  ports:
    - {protocol: UDP, port: 5353}
    - {protocol: TCP, port: 5353}
{{- end -}}
