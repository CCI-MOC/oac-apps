{{- /* Hub Alertmanager, same shape as MCO's for the platform, per ACM version of the hub. */}}
{{- define "uwm.hubAlertmanager" -}}
{{- $host := required "hubAlertmanager.host is required" .host }}
{{- $suffix := required "hubAlertmanager.secretSuffix is required" .secretSuffix }}
{{- if not (has .mode (list "route" "mtls")) }}
{{- fail "hubAlertmanager.mode must be route or mtls" }}
{{- end -}}
additionalAlertmanagerConfigs:
  - apiVersion: v2
    scheme: https
    {{- if eq .mode "mtls" }}
    pathPrefix: /api/alertmanager/v2/default
    {{- end }}
    staticConfigs:
      - {{ $host }}
    bearerToken:
      name: observability-alertmanager-accessor-{{ $suffix }}
      key: token
    tlsConfig:
      {{- if eq .mode "mtls" }}
      ca:
        key: ca.crt
        name: obs-alertmanager-mtls-ca-{{ $suffix }}
      cert:
        key: tls.crt
        name: obs-alertmanager-mtls-cert-{{ $suffix }}
      key:
        key: tls.key
        name: obs-alertmanager-mtls-cert-{{ $suffix }}
      {{- else }}
      ca:
        name: hub-alertmanager-router-ca-{{ $suffix }}
        key: service-ca.crt
      {{- end }}
      insecureSkipVerify: false
{{- end }}
