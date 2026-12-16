// Home Assistant itself (formerly the pajikos/home-assistant Helm chart).
//
// PERSISTENCE: /config lives on the PVC created by the StatefulSet's
// volumeClaimTemplate. The StatefulSet name ('homeassistant'), the template name
// ('homeassistant') and its spec below MUST stay identical to what the chart
// rendered -- together they make the claim `homeassistant-homeassistant-0`, which is
// how the StatefulSet adopts the existing volume instead of creating a new one.
// The claim is deliberately not a rendered object (Flux never prunes it) and the
// retention policy below stops Kubernetes deleting it with the StatefulSet.
local k = import 'k.libsonnet';

{
  local this = self,
  local cfg = $._config,
  local name = 'homeassistant',
  // Do not change: the StatefulSet selector is immutable and the Service and
  // ServiceMonitor select on it.
  local selector = {
    'app.kubernetes.io/name': name,
    'app.kubernetes.io/instance': name,
  },
  // Metadata labels. Kept apart from `selector`: the selector is immutable and must
  // never grow, while these may change freely.
  local labels = selector { 'app.kubernetes.io/managed-by': 'Tanka' },
  // Host devices (name -> host path) mounted at the same path inside the container.
  local devices = $._config.devices,

  haServiceAccount:
    k.core.v1.serviceAccount.new(name) + k.core.v1.serviceAccount.metadata.withLabels(labels),

  haService:
    local svc = k.core.v1.service;
    local port = k.core.v1.servicePort;
    svc.new(name, selector, [port.withName('http') + port.withPort(cfg.port) + port.withTargetPort('http') + port.withProtocol('TCP')])
    + svc.metadata.withLabels(labels)
    + svc.spec.withType('ClusterIP'),

  // Relabeling rules applied to every scraped sample (ServiceMonitor `metricRelabelings`).
  // Mix in more with `haMetricRelabelings+:: [...]`, for example to drop metric families.
  haMetricRelabelings:: [],

  // Scrapes Home Assistant's Prometheus integration (`prometheus:` in configuration.yaml)
  // at /api/prometheus. HA requires auth on every request, so set `metricsTokenSecret`
  // to a { name, key } secret holding a long-lived access token.
  haMetricsEndpoint:: {
                        port: 'http',
                        path: '/api/prometheus',
                        interval: cfg.metricsInterval,
                      }
                      + (if cfg.metricsTokenSecret != null then { bearerTokenSecret: cfg.metricsTokenSecret } else {})
                      + (if std.length(this.haMetricRelabelings) > 0 then { metricRelabelings: this.haMetricRelabelings } else {}),

  haServiceMonitor: if !cfg.metricsEnabled then {} else {
    apiVersion: 'monitoring.coreos.com/v1',
    kind: 'ServiceMonitor',
    metadata: { name: name, labels: labels },
    spec: {
      endpoints: [this.haMetricsEndpoint],
      selector: { matchLabels: selector },
    },
  },

  haContainer:: {
    name: name,
    image: $._images.homeassistant,
    imagePullPolicy: 'IfNotPresent',
    ports: [{ name: 'http', containerPort: cfg.port, protocol: 'TCP' }],
    // Zigbee/Thread dongles need the extra permissions.
    securityContext: { privileged: true },
    livenessProbe: {
      httpGet: { path: '/', port: 'http', scheme: 'HTTP' },
      periodSeconds: 20,
      timeoutSeconds: 2,
      failureThreshold: 3,
      successThreshold: 1,
    },
    readinessProbe: {
      httpGet: { path: '/', port: 'http', scheme: 'HTTP' },
      periodSeconds: 10,
      timeoutSeconds: 1,
      failureThreshold: 3,
      successThreshold: 1,
    },
    volumeMounts:
      [{ name: name, mountPath: '/config' }]
      + [{ name: d, mountPath: devices[d] } for d in std.objectFields(devices)]
      + this.haProvisioningMounts,
  },

  haStatefulSet:
    local s = k.apps.v1.statefulSet;
    local pvc = k.core.v1.persistentVolumeClaim;
    s.new(
      name,
      1,
      [this.haContainer],
      // IMMUTABLE and identical to the Helm render: name + spec define the claim
      // (homeassistant-homeassistant-0) holding /config. No storageClassName: the
      // existing claim uses the cluster default.
      [
        pvc.metadata.withName(name)
        + pvc.spec.withAccessModes(['ReadWriteOnce'])
        + pvc.spec.resources.withRequests({ storage: cfg.storageSize }),
      ],
    )
    + s.metadata.withLabels(labels)
    + s.spec.withServiceName(name)
    // new() would add a `name` label; the selector is immutable and must stay as it was.
    + s.spec.selector.withMatchLabels(selector)
    // Never let Kubernetes garbage-collect the /config claim (this is the
    // default; spelled out because the data on it is not reproducible).
    + s.spec.persistentVolumeClaimRetentionPolicy.withWhenDeleted('Retain')
    + s.spec.persistentVolumeClaimRetentionPolicy.withWhenScaled('Retain')
    + s.spec.template.metadata.withLabels(labels)
    // The configuration.yaml mount is a subPath, which never updates in place.
    + (if cfg.configuration != null then s.spec.template.metadata.withAnnotations({ 'checksum/configuration': std.md5(this.haConfiguration) }) else {})
    + s.spec.template.spec.withHostNetwork(true)
    + s.spec.template.spec.withServiceAccountName(name)
    + s.spec.template.spec.withVolumes(
      [{ name: d, hostPath: { path: devices[d] } } for d in std.objectFields(devices)]
      + this.haProvisioningVolumes
    )
    + (if $._config.nodeName != null then s.spec.template.spec.withNodeSelector({ 'kubernetes.io/hostname': $._config.nodeName }) else {}),
}
