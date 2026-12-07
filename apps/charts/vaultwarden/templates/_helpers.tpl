{{- define "vaultwarden.databasePassword" -}}
{{- if not (hasKey .Values "_databasePassword") -}}
{{- $secret := lookup "v1" "Secret" .Values.global.postgresql.namespace (printf "%s-database" .Chart.Name) -}}
{{- $_ := set .Values "_databasePassword" (dig "data" "password" (randAlphaNum 32 | b64enc) $secret) -}}
{{- end -}}
{{- .Values._databasePassword -}}
{{- end }}
