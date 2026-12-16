local ha =
  (import '../../../main.libsonnet')
  + { _config+:: { metricsEnabled: true } }
  + {
    metric_relabelings+:: [{
      sourceLabels: ['__name__'],
      regex: 'homeassistant_(entity_info|entity_available)',
      action: 'drop',
    }],
  };
local ep = ha.haServiceMonitor.spec.endpoints[0];

assert ha.haServiceMonitor.kind == 'ServiceMonitor';
assert !std.objectHas(ep, 'bearerTokenSecret');
assert ep.metricRelabelings[0].action == 'drop';
ha
