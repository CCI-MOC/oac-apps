{{- /*
Slack title and text in the MOC 1.0 style. Platform alerts have no cluster
label, so they get the managed_cluster UUID instead.
*/}}
{{- define "acm-observability.alertmanagerTemplates" -}}
{{ `{{ define "moc.title" }}{{ if eq .Status "resolved" }}RESOLVED {{ end }}{{ .CommonLabels.severity | toUpper }} {{ with .CommonAnnotations.summary }}{{ . }}{{ else }}{{ .CommonLabels.alertname }}{{ end }}{{ if not .CommonLabels.cluster }}{{ with .CommonLabels.managed_cluster }} ({{ . }}){{ end }}{{ end }}{{ end }}` }}
{{ `{{ define "moc.text" }}{{ range .Alerts }}{{ or .Annotations.description .Annotations.message .Annotations.summary }}` }}
{{ `{{ end }}{{ end }}` }}
{{ `{{ define "moc.heartbeat" }}OK alerting pipeline works ({{ .CommonLabels.managed_cluster }}){{ end }}` }}
{{- end }}
