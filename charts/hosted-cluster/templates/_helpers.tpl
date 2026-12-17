{{/*
Return the hub-level base domain, failing if it has not been set.
baseDomain is a per-hub value with no safe default; it must be supplied via a
hub-level values file (hosted-clusters/<hub>/values.yaml).
*/}}
{{- define "hosted-cluster.baseDomain" -}}
{{- required "baseDomain must be set (supply it in the hub-level values file hosted-clusters/<hub>/values.yaml)" .Values.baseDomain -}}
{{- end -}}

{{/*
Return the hub's management cluster name, failing if it has not been set.
managementCluster is a per-hub value with no safe default; it must be supplied
via a hub-level values file (hosted-clusters/<hub>/values.yaml).
*/}}
{{- define "hosted-cluster.managementCluster" -}}
{{- required "managementCluster must be set (supply it in the hub-level values file hosted-clusters/<hub>/values.yaml)" .Values.managementCluster -}}
{{- end -}}

{{/*
Return the hub-level internal HCP domain, failing if unset.
*/}}
{{- define "hosted-cluster.hcpInternalDomain" -}}
{{- required "hcpInternalDomain must be set (supply it in the hub-level values file hosted-clusters/<hub>/values.yaml)" .Values.hcpInternalDomain -}}
{{- end -}}

{{/*
Return the hub-level external HCP domain, defaulting to the internal domain.
*/}}
{{- define "hosted-cluster.hcpExternalDomain" -}}
{{- .Values.hcpExternalDomain | default (include "hosted-cluster.hcpInternalDomain" .) -}}
{{- end -}}

{{/*
Resolve a service's domain from its facing.
Expects a dict with keys: facing, ctx (root context).
*/}}
{{- define "hosted-cluster.facingDomain" -}}
{{- if eq .facing "external" -}}
{{- include "hosted-cluster.hcpExternalDomain" .ctx -}}
{{- else if eq .facing "base" -}}
{{- include "hosted-cluster.baseDomain" .ctx -}}
{{- else -}}
{{- include "hosted-cluster.hcpInternalDomain" .ctx -}}
{{- end -}}
{{- end -}}

{{/*
Service metadata shared across templates.
*/}}
{{- define "hosted-cluster.serviceDefaults" -}}
APIServer:
  prefix: api-internal
  defaultType: LoadBalancer
  k8sServiceName: kube-apiserver
  facing: internal
Ignition:
  prefix: ignition
  defaultType: Route
  k8sServiceName: ignition-server
  facing: internal
Konnectivity:
  prefix: konnectivity
  defaultType: Route
  k8sServiceName: konnectivity-server
  facing: internal
OAuthServer:
  prefix: oauth
  defaultType: Route
  k8sServiceName: oauth-openshift
  facing: external
OIDC:
  prefix: ""
  defaultType: Route
  k8sServiceName: ""
  facing: base
{{- end -}}

{{/*
Derive the hostname for a service.
Expects a dict with keys: serviceConfig, prefix, facing, clusterName, ctx.
Returns the hostname string, or empty string if none can be derived.
*/}}
{{- define "hosted-cluster.serviceHostname" -}}
{{- $hostname := dig "hostname" "" .serviceConfig -}}
{{- if not $hostname -}}
  {{- if .prefix -}}
    {{- $domain := include "hosted-cluster.facingDomain" (dict "facing" .facing "ctx" .ctx) -}}
    {{- $hostname = printf "%s-%s.%s" .prefix .clusterName $domain -}}
  {{- end -}}
{{- end -}}
{{- $hostname -}}
{{- end -}}

{{/*
Derive the OAuth server hostname from the root context (.).
Mirrors the derivation used for the OAuthServer service publishing strategy.
*/}}
{{- define "hosted-cluster.oauthHostname" -}}
{{- $clusterName := required "clusterName is required" .Values.clusterName -}}
{{- $defaults := include "hosted-cluster.serviceDefaults" . | fromYaml -}}
{{- $svcDef := index $defaults "OAuthServer" -}}
{{- $serviceConfig := dig "OAuthServer" dict .Values.services -}}
{{- include "hosted-cluster.serviceHostname" (dict "serviceConfig" $serviceConfig "prefix" $svcDef.prefix "facing" $svcDef.facing "clusterName" $clusterName "ctx" .) -}}
{{- end -}}

{{/*
Derive the external API DNS name (kubeAPIServerDNSName).
*/}}
{{- define "hosted-cluster.kubeAPIServerDNSName" -}}
{{- $clusterName := required "clusterName is required" .Values.clusterName -}}
{{- .Values.kubeAPIServerDNSName | default (printf "api-external-%s.%s" $clusterName (include "hosted-cluster.hcpExternalDomain" .)) -}}
{{- end -}}

{{/*
Resolve the mocsso OpenID clientID, defaulting to clusterName.
*/}}
{{- define "hosted-cluster.mocssoClientID" -}}
{{- $clusterName := required "clusterName is required" .Values.clusterName -}}
{{- .Values.oauth.mocsso.clientID | default $clusterName -}}
{{- end -}}

{{/*
Resolve the mocsso client secret name, defaulting to "<clientID>-keycloak-client-secret".
*/}}
{{- define "hosted-cluster.mocssoSecretName" -}}
{{- $clientID := include "hosted-cluster.mocssoClientID" . -}}
{{- .Values.oauth.mocsso.secretName | default (printf "%s-keycloak-client-secret" $clientID) -}}
{{- end -}}

{{/*
Synthesize the single mocsso OpenID identityProviders entry from
.Values.oauth.mocsso.
*/}}
{{- define "hosted-cluster.mocssoIdentityProvider" -}}
name: {{ .Values.oauth.mocsso.name }}
mappingMethod: {{ .Values.oauth.mocsso.mappingMethod }}
type: OpenID
openID:
  clientID: {{ include "hosted-cluster.mocssoClientID" . }}
  clientSecret:
    name: {{ include "hosted-cluster.mocssoSecretName" . }}
  claims:
    preferredUsername:
      - preferred_username
      - username
    name:
      - name
      - full name
    email:
      - email
    groups:
      - groups
  issuer: {{ .Values.oauth.mocsso.issuer }}
  extraScopes:
    - groups
{{- end -}}

{{/*
Synthesize the matching externalSecrets entry for mocsso, fetching the OpenID
client secret from AWS Secrets Manager.
*/}}
{{- define "hosted-cluster.mocssoExternalSecret" -}}
{{- $clusterName := required "clusterName is required" .Values.clusterName -}}
{{- $managementCluster := include "hosted-cluster.managementCluster" . -}}
{{- $secretName := include "hosted-cluster.mocssoSecretName" . -}}
name: {{ $secretName }}
spec:
  refreshInterval: 1h
  target:
    name: {{ $secretName }}
  data:
    - secretKey: clientSecret
      remoteRef:
        key: cluster/{{ $managementCluster }}/hostedcluster/{{ $clusterName }}/keycloak-oidc
        property: client_secret
{{- end -}}

{{/*
A pool's machineConfigs as a JSON list: its own entries, plus the root disk
encryption entry when `rootDiskEncryption.clevis` is set, the platform is
Agent, and the pool neither opts out (`rootDiskEncryption: false`) nor already
defines an entry named 98-root-luks-tang. Called with (dict "root" $ "pool" $pool).
It is appended last, where hand-written pools keep it, so a pool that moves
from its own entry to this one renders the same ConfigMap and NodePool config.
*/}}
{{- define "hosted-cluster.poolMachineConfigs" -}}
{{- $root := .root }}
{{- $pool := .pool }}
{{- $mcs := $pool.machineConfigs | default list }}
{{- $enc := $root.Values.rootDiskEncryption | default dict }}
{{- $platformType := $root.Values.platform.type | default "Agent" }}
{{- $has := false }}
{{- range $mcs }}
{{- if eq .name "98-root-luks-tang" }}{{ $has = true }}{{ end }}
{{- end }}
{{- $optedOut := and (hasKey $pool "rootDiskEncryption") (eq (toString $pool.rootDiskEncryption) "false") }}
{{- if and $enc.clevis (eq $platformType "Agent") (not $optedOut) (not $has) }}
{{- $luks := dict
      "name" "root"
      "device" "/dev/disk/by-partlabel/root"
      "label" "luks-root"
      "wipeVolume" true
      "options" (list "--cipher" "aes-xts-plain64" "--pbkdf" "pbkdf2")
      "clevis" $enc.clevis }}
{{- $mcs = append $mcs (dict
      "name" "98-root-luks-tang"
      "kernelArguments" (list "rd.neednet=1")
      "luks" (list $luks)
      "filesystems" (list (dict "device" "/dev/mapper/root" "format" "xfs" "label" "root" "wipeFilesystem" true))) }}
{{- end }}
{{- toJson $mcs }}
{{- end -}}
