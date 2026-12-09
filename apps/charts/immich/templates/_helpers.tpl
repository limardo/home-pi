{{- define "immich.databasePassword" -}}
{{- if not (hasKey .Values "_databasePassword") -}}
{{- $secret := lookup "v1" "Secret" .Values.global.postgresql.namespace (printf "%s-database" .Chart.Name) -}}
{{- $_ := set .Values "_databasePassword" (dig "data" "password" (randAlphaNum 32 | b64enc) $secret) -}}
{{- end -}}
{{- .Values._databasePassword -}}
{{- end }}

{{- /* Secret immich-oidc comes from the authelia chart: on a new cluster it is empty until the next apps:update */ -}}
{{- define "immich.configuration" -}}
{{- $secret := lookup "v1" "Secret" .Release.Namespace (printf "%s-oidc" .Chart.Name) -}}
{{- $oauth := dict
  "issuerUrl" .Values.oidc.issuer
  "clientSecret" (dig "data" "client-secret" "" $secret | b64dec)
-}}
{{- $configuration := deepCopy .Values.config.immich.configuration -}}
{{- $_ := set $configuration "oauth" (mergeOverwrite (deepCopy (get $configuration "oauth" | default dict)) $oauth) -}}
{{- toYaml $configuration -}}
{{- end }}
