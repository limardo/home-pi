{{- define "netbird.databases" -}}
{{ .Chart.Name }} {{ .Chart.Name }}-idp
{{- end }}

{{- define "netbird.databasePassword" -}}
{{- $root := index . 0 -}}
{{- $role := index . 1 -}}
{{- $cache := printf "_password_%s" $role -}}
{{- if not (hasKey $root.Values $cache) -}}
{{- $secret := lookup "v1" "Secret" $root.Values.global.postgresql.namespace (printf "%s-database" $role) -}}
{{- $_ := set $root.Values $cache (dig "data" "password" (randAlphaNum 32 | b64enc) $secret | b64dec) -}}
{{- end -}}
{{- get $root.Values $cache -}}
{{- end }}

{{- define "netbird.key" -}}
{{- $root := index . 0 -}}
{{- $key := index . 1 -}}
{{- $cache := printf "_key_%s" $key -}}
{{- if not (hasKey $root.Values $cache) -}}
{{- $secret := lookup "v1" "Secret" $root.Release.Namespace (printf "%s-keys" $root.Chart.Name) -}}
{{- $_ := set $root.Values $cache (dig "data" $key (randAlphaNum 32 | b64enc) $secret | b64dec) -}}
{{- end -}}
{{- get $root.Values $cache -}}
{{- end }}

{{- define "netbird.dsn" -}}
{{- $root := index . 0 -}}
{{- $role := index . 1 -}}
host={{ $root.Values.global.postgresql.host }} port=5432 user={{ $role }} password={{ include "netbird.databasePassword" (list $root $role) }} dbname={{ $role }} sslmode=require
{{- end }}

{{- define "netbird.serverLabels" -}}
{{ include "apps.selectorLabels" . }}
app.kubernetes.io/component: server
{{- end }}

{{- define "netbird.dashboardLabels" -}}
{{ include "apps.selectorLabels" . }}
app.kubernetes.io/component: dashboard
{{- end }}

{{- define "netbird.routerLabels" -}}
{{ include "apps.selectorLabels" . }}
app.kubernetes.io/component: router
{{- end }}
