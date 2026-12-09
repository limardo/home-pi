{{- define "authelia.databasePassword" -}}
{{- if not (hasKey .Values "_databasePassword") -}}
{{- $secret := lookup "v1" "Secret" .Values.global.postgresql.namespace (printf "%s-database" .Chart.Name) -}}
{{- $_ := set .Values "_databasePassword" (dig "data" "password" (randAlphaNum 32 | b64enc) $secret) -}}
{{- end -}}
{{- .Values._databasePassword -}}
{{- end }}

{{- /* Generated once and kept with lookup; values are base64, as in Secret data */ -}}
{{- define "authelia.keys" -}}
{{- if not (hasKey .Values "_keys") -}}
{{- $old := (lookup "v1" "Secret" .Release.Namespace (printf "%s-keys" .Chart.Name)).data | default dict -}}
{{- $keys := dict
  "storage-encryption-key" (get $old "storage-encryption-key" | default (randAlphaNum 64 | b64enc))
  "reset-password-jwt-secret" (get $old "reset-password-jwt-secret" | default (randAlphaNum 64 | b64enc))
  "oidc-hmac-secret" (get $old "oidc-hmac-secret" | default (randAlphaNum 64 | b64enc))
  "oidc-jwks-key" (get $old "oidc-jwks-key" | default (genPrivateKey "rsa" | b64enc))
-}}
{{- range $id, $_ := .Values.oidc.clients -}}
{{- $secret := get $old (printf "oidc-client-%s-secret" $id) | default (randAlphaNum 64 | b64enc) -}}
{{- $_ := set $keys (printf "oidc-client-%s-secret" $id) $secret -}}
{{- /* bcrypt has a random salt: keep the digest too, or every upgrade changes the config */ -}}
{{- $_ := set $keys (printf "oidc-client-%s-digest" $id) (get $old (printf "oidc-client-%s-digest" $id) | default ($secret | b64dec | bcrypt | b64enc)) -}}
{{- end -}}
{{- $_ := set .Values "_keys" $keys -}}
{{- end -}}
{{- end }}
