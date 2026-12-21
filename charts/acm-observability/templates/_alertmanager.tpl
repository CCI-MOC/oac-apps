{{- /* MOC 1.0 style Slack title and text; clusterNames maps local-cluster to the hub name. */}}
{{- define "acm-observability.alertmanagerClusterName" -}}
{{ `{{ $label := or .CommonLabels.cluster .CommonLabels.cluster_name .CommonLabels.managed_cluster }}{{ $name := $label }}` }}
{{- range $label, $name := .Values.alertmanager.clusterNames }}
{{- printf `{{ if eq $label %q }}{{ $name = %q }}{{ end }}` $label $name }}
{{- end }}
{{- end }}
{{- define "acm-observability.alertmanagerTemplates" -}}
{{- $clusterName := include "acm-observability.alertmanagerClusterName" . }}
{{- $hub := get .Values.alertmanager.clusterNames "local-cluster" | default "local-cluster" }}
{{ `{{ define "moc.title" }}` }}{{ $clusterName }}{{ printf `{{ $summary := reReplaceAll "^local-cluster " "%s " (or .CommonAnnotations.summary .CommonLabels.alertname) }}` $hub }}{{ `{{ if eq .Status "resolved" }}RESOLVED {{ end }}{{ .CommonLabels.severity | toUpper }} {{ $summary }}{{ if and $name (not (match (printf "^%s " $name) $summary)) }} ({{ $name }}){{ end }}{{ end }}` }}
{{ `{{ define "moc.text" }}{{ range .Alerts }}` }}{{ printf `{{ reReplaceAll "(^|The |cluster |on )local-cluster\\b" "${1}%s" (or .Annotations.description .Annotations.message .Annotations.summary "") }}` $hub }}
{{ `{{ end }}{{ end }}` }}
{{ `{{ define "moc.heartbeat" }}` }}{{ $clusterName }}{{ `OK alerting pipeline works ({{ $name }}){{ end }}` }}
{{- end }}
