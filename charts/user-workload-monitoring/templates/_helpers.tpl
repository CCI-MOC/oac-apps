{{- /* Hub Alertmanager, same shape as MCO's for the platform. */}}
{{- define "uwm.hubAlertmanager" -}}
additionalAlertmanagerConfigs:
  - apiVersion: v2
    scheme: https
    staticConfigs:
      - {{ required "hubAlertmanager.host is required" .host }}
    bearerToken:
      name: observability-alertmanager-accessor-{{ required "hubAlertmanager.secretSuffix is required" .secretSuffix }}
      key: token
    tlsConfig:
      ca:
        name: hub-alertmanager-router-ca-{{ .secretSuffix }}
        key: service-ca.crt
      insecureSkipVerify: false
{{- end }}
