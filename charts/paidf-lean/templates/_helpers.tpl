{{- define "paidf-lean.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "paidf-lean.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name (include "paidf-lean.name" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "paidf-lean.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | quote }}
app.kubernetes.io/name: {{ include "paidf-lean.name" . | quote }}
app.kubernetes.io/instance: {{ .Release.Name | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service | quote }}
app.kubernetes.io/part-of: paidf
{{- end -}}

{{- define "paidf-lean.serviceAccountName" -}}
{{- if .Values.workflows.serviceAccountName -}}
{{- .Values.workflows.serviceAccountName -}}
{{- else -}}
{{- include "paidf-lean.fullname" . -}}-workflow
{{- end -}}
{{- end -}}

{{- define "paidf-lean.modelCacheClaim" -}}
{{- if .Values.modelCache.existingClaim -}}
{{- .Values.modelCache.existingClaim -}}
{{- else -}}
{{- .Values.modelCache.pvcName -}}
{{- end -}}
{{- end -}}

{{- define "paidf-lean.imagePullSecrets" -}}
{{- if .Values.global.imagePullSecrets }}
imagePullSecrets:
{{- range .Values.global.imagePullSecrets }}
  - name: {{ . | quote }}
{{- end }}
{{- end }}
{{- end -}}

{{- define "paidf-lean.gpuPlacement" -}}
{{- with .Values.global.gpu.nodeSelector }}
nodeSelector:
{{ toYaml . | indent 2 }}
{{- end }}
{{- with .Values.global.gpu.tolerations }}
tolerations:
{{ toYaml . | indent 2 }}
{{- end }}
{{- end -}}

{{- define "paidf-lean.workflowDefaults" -}}
serviceAccountName: {{ include "paidf-lean.serviceAccountName" . | quote }}
activeDeadlineSeconds: {{ .Values.workflows.activeDeadlineSeconds }}
ttlStrategy:
{{ toYaml .Values.workflows.ttlStrategy | indent 2 }}
podGC:
{{ toYaml .Values.workflows.podGC | indent 2 }}
{{- end -}}

{{- define "paidf-lean.argo" -}}
{{- printf "{{%s}}" . -}}
{{- end -}}
