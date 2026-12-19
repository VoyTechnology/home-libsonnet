// Overrides: an env var, a replaced volume and a container mixin.
local m = (import '../../../main.libsonnet') {
  _config+:: { namespace: 'cloud', host: 'cloud.example.com' },
  env+:: { OC_LOG_LEVEL: 'debug' },
  volumes+:: { data: { persistentVolumeClaim: { claimName: 'data' } } },
  container+:: { volumeMounts+: [{ name: 'extra', mountPath: '/extra' }] },
};

local pod = m.deployment.spec.template.spec;
local c = pod.containers[0];
assert m.deployment.spec.selector.matchLabels == { app: 'opencloud' };
assert m.deployment.spec.strategy.type == 'Recreate';
assert [e.name for e in c.env] == [
  'OC_INSECURE',
  'OC_LOG_LEVEL',
  'OC_URL',
  'PROXY_HTTP_ADDR',
  'PROXY_TLS',
];
local vol(n) = [v for v in pod.volumes if v.name == n][0];
assert vol('config') == { name: 'config', emptyDir: {} };
assert c.resources.limits.memory == '2Gi';
assert vol('data').persistentVolumeClaim.claimName == 'data';
assert m.service.spec.selector == m.deployment.spec.selector.matchLabels;
m
