# OpenShift reference

Load this file only when targeting an OpenShift cluster (OKD / OCP). For pod
and container security contexts, arbitrary UIDs, and SCC grants, read
[pod-security-context.md](pod-security-context.md) first.

## Security contexts and SCCs (summary)

- Leave `runAsUser`, `runAsGroup`, and `fsGroup` unset by default so
  `restricted-v2` assigns them from the namespace range (WKL-02).
- Containers run with an arbitrary UID in group `0`: mount `emptyDir` or a PVC
  for every writable path, listen on ports `>= 1024`, and never run `chown` to
  a fixed UID.
- Do not set `pod-security.kubernetes.io/*` labels manually on OpenShift
  namespaces unless intentionally disabling SCC label sync
  (`security.openshift.io/scc.podSecurityLabelSync`).
- If a workload needs a non-default SCC, ship the `Role` + `RoleBinding`
  granting `use` on that SCC and declare it as an accepted deviation (WKL-03).

## External exposure (`Route`)

On OpenShift, `route.openshift.io/v1` `Route` is the native L7 exposure
resource when Gateway API is not used.

```yaml
{{- if .Values.route.enabled }}
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: {{ include "CHART.fullname" . }}
  labels:
    {{- include "CHART.labels" . | nindent 4 }}
  {{- with .Values.route.annotations }}
  annotations:
    {{- toYaml . | nindent 4 }}
  {{- end }}
spec:
  {{- with .Values.route.host }}
  host: {{ . | quote }}
  {{- end }}
  to:
    kind: Service
    name: {{ include "CHART.fullname" . }}
    weight: 100
  port:
    targetPort: http
  tls:
    termination: {{ .Values.route.tls.termination | default "edge" | quote }}
    insecureEdgeTerminationPolicy: {{ .Values.route.tls.insecureEdgeTerminationPolicy | default "Redirect" | quote }}
  wildcardPolicy: None
{{- end }}
```

- Prefer `edge` or `reencrypt` TLS with `insecureEdgeTerminationPolicy: Redirect`.
- Use `passthrough` only when the pod terminates TLS itself.
- Leave `spec.host` optional so OpenShift can generate the default cluster
  domain hostname when omitted.
- When the cluster runs Gateway API, see [gateway-api.md](gateway-api.md)
  instead of adding a new `Route`.

## NetworkPolicies on OpenShift

Two defaults differ from vanilla Kubernetes:

1. **Cluster DNS** runs in `openshift-dns` on port `5353` (UDP and TCP), not
   `kube-system` port `53`:

```yaml
egress:
  - to:
      - namespaceSelector:
          matchLabels:
            kubernetes.io/metadata.name: openshift-dns
    ports:
      - protocol: UDP
        port: 5353
      - protocol: TCP
        port: 5353
```

2. **Ingress from the OpenShift router** requires allowing traffic from the
   ingress namespace (`network.openshift.io/policy-group: ingress`):

```yaml
ingress:
  - from:
      - namespaceSelector:
          matchLabels:
            network.openshift.io/policy-group: ingress
    ports:
      - protocol: TCP
        port: 8080
```

## Helm & Argo CD specifics on OpenShift

- `kubeVersion` in `Chart.yaml` must end with `-0` (e.g. `>=1.27.0-0`) because
  OpenShift server versions carry suffixes that Helm treats as pre-releases.
- OpenShift CRDs (`Route`, `EgressIP`, operator CRDs) are cluster-provided:
  never bundle them in `crds/` (CRD-01), and verify field schemas with
  `oc explain <kind> --recursive` (CRD-03).
