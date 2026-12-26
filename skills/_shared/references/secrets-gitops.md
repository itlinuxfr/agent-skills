# Secrets in GitOps reference

Load this file when a chart or Kubernetes manifest needs credentials, tokens,
or certificates in a GitOps workflow (Argo CD / Flux). Never commit plaintext
secrets to versioned `values.yaml` or manifests (VAL-06, WKL-09).

## Choosing a pattern

| Pattern | When to use | CRD required |
|---|---|---|
| **ExternalSecret (ESO)** | Preferred when secrets live in Vault, AWS/GCP/Azure Secrets Manager, or another external store | `external-secrets.io` |
| **SealedSecret** | Encrypted secret committed directly to Git, decrypted in-cluster by the Sealed Secrets controller | `bitnami.com/v1alpha1` |
| **Existing native `Secret`** | Portable fallback: the `Secret` is created out-of-band and referenced by name (`existingSecret`) | None |

Always support the `existingSecret` fallback in reusable charts so the chart
works on clusters without ESO or Sealed Secrets.

## 1. External Secrets Operator (`ExternalSecret`)

Check the served `apiVersion` on the target cluster (`kubectl explain externalsecret`):
recent ESO versions serve `external-secrets.io/v1` (older releases use `v1beta1`).

```yaml
{{- if .Values.externalSecret.enabled }}
apiVersion: external-secrets.io/v1
kind: ExternalSecret
metadata:
  name: {{ include "CHART.fullname" . }}
  labels:
    {{- include "CHART.labels" . | nindent 4 }}
  annotations:
    argocd.argoproj.io/sync-options: SkipDryRunOnMissingResource=true
spec:
  refreshInterval: {{ .Values.externalSecret.refreshInterval | default "1h" | quote }}
  secretStoreRef:
    name: {{ required "externalSecret.secretStoreRef.name is required" .Values.externalSecret.secretStoreRef.name | quote }}
    kind: {{ .Values.externalSecret.secretStoreRef.kind | default "ClusterSecretStore" | quote }}
  target:
    name: {{ include "CHART.fullname" . }}
    creationPolicy: Owner
  data:
    {{- toYaml .Values.externalSecret.data | nindent 4 }}
{{- end }}
```

## 2. Bitnami Sealed Secrets (`SealedSecret`)

A `SealedSecret` is generated with `kubeseal` and committed to the GitOps repo
(usually outside the chart, or rendered from encrypted values):

```yaml
apiVersion: bitnami.com/v1alpha1
kind: SealedSecret
metadata:
  name: my-app-secret
  namespace: production
  annotations:
    argocd.argoproj.io/sync-options: SkipDryRunOnMissingResource=true
spec:
  encryptedData:
    password: AgBy3i4OJSWK+PiTySYZZA9rO43cGDEq...
  template:
    metadata:
      name: my-app-secret
      namespace: production
    type: Opaque
```

- Be explicit about encryption scope (`strict` by default — bound to exact
  namespace + name; `namespace-wide` or `cluster-wide` only when justified).
- Document the controller prerequisite in the chart README (STR-06).

## 3. Native `Secret` fallback (`existingSecret`)

Expose `existingSecret: ""` in `values.yaml` and consume it via `secretKeyRef`
or a read-only projected/secret volume:

```yaml
env:
  - name: DB_PASSWORD
    valueFrom:
      secretKeyRef:
        name: {{ .Values.existingSecret | default (include "CHART.fullname" .) | quote }}
        key: password
```

- Never put secret values in `env[].value`, `command`, `args`, or a `ConfigMap`
  (WKL-09).
- Avoid generating random passwords in Helm templates (`randAlphaNum` breaks
  Argo CD determinism, TPL-04).
