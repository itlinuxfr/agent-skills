# Gateway API reference

Load this file when exposing HTTP/HTTPS workloads with Kubernetes Gateway API
(`gateway.networking.k8s.io/v1` `HTTPRoute`) instead of `Ingress` or OpenShift
`Route`.

## Prerequisites

- Gateway API CRDs (`gateway.networking.k8s.io/v1`) and a conforming controller
  (e.g. Envoy Gateway, Istio, Cilium, OpenShift Gateway API) must be installed
  on the cluster.
- Document the required Gateway API version and expected `Gateway` /
  `GatewayClass` in the chart's README prerequisites (STR-06).
- Never bundle Gateway API CRDs inside an application chart (CRD-01).

## `HTTPRoute` template

```yaml
{{- if .Values.httpRoute.enabled }}
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: {{ include "CHART.fullname" . }}
  labels:
    {{- include "CHART.labels" . | nindent 4 }}
  annotations:
    argocd.argoproj.io/sync-options: SkipDryRunOnMissingResource=true
    {{- with .Values.httpRoute.annotations }}
    {{- toYaml . | nindent 4 }}
    {{- end }}
spec:
  parentRefs:
    {{- toYaml .Values.httpRoute.parentRefs | nindent 4 }}
  {{- with .Values.httpRoute.hostnames }}
  hostnames:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  rules:
    {{- range .Values.httpRoute.rules }}
    - {{- with .matches }}
      matches:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .filters }}
      filters:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      backendRefs:
        - name: {{ include "CHART.fullname" $ }}
          port: {{ $.Values.service.port }}
          weight: {{ .weight | default 1 }}
    {{- end }}
{{- end }}
```

## Recommended `values.yaml` shape

```yaml
httpRoute:
  # -- Creates a Gateway API HTTPRoute resource.
  enabled: false
  # -- Additional annotations for the HTTPRoute.
  annotations: {}
  # -- Gateways this route attaches to (required when httpRoute.enabled is true).
  # Example: [{ name: public-gateway, namespace: gateway-system, sectionName: https }]
  parentRefs: []
  # -- Hostnames matched by this route.
  hostnames: []
  # -- Routing rules (path matches and optional filters).
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /
```

## Validation & schema rules

- In `values.schema.json`, add an `if/then` block requiring `parentRefs`
  (`minItems: 1`) when `httpRoute.enabled` is `true`, so default rendering
  succeeds with `enabled: false` (VAL-05, VAL-07).
- Cross-namespace attachment (`parentRefs[].namespace` different from the
  route's namespace) requires the target `Gateway` listener's `allowedRoutes`
  to permit the route's namespace.
- For TLS termination, configure listeners on the `Gateway` (not on the
  `HTTPRoute`), and use a `RequestRedirect` filter if HTTP-to-HTTPS redirection
  is needed.
