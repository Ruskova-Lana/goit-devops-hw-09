{{- define "django-app.fullname" -}}
{{- if contains .Chart.Name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "django-app.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: {{ include "django-app.fullname" . }}
{{- end -}}

{{- define "django-app.selectorLabels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{- define "django-app.postgresName" -}}
{{- printf "%s-postgres" (include "django-app.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "django-app.postgresHost" -}}
{{- if .Values.config.POSTGRES_HOST -}}
{{- .Values.config.POSTGRES_HOST -}}
{{- else -}}
{{- include "django-app.postgresName" . -}}
{{- end -}}
{{- end -}}
