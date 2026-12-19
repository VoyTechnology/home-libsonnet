// Overrides: hostPath storage on a node, an env var and a container mixin.
local m = (import '../../../main.libsonnet') {
  _config+:: { namespace: 'cloud', url: 'https://cloud.example.com', hostPath: '/storage/cloud', nodeName: 'node' },
  opencloud_env+:: { OC_LOG_LEVEL: 'debug' },
  opencloud_container+:: { volumeMounts+: [{ name: 'extra', mountPath: '/extra' }] },
};

local dep = m.opencloudDeployment;
local pod = dep.spec.template.spec;
local c = pod.containers[0];
assert dep.spec.selector.matchLabels == { app: 'opencloud' };
assert dep.spec.strategy.type == 'Recreate';
assert [e.name for e in c.env] == ['OC_INSECURE', 'OC_LOG_LEVEL', 'OC_URL', 'PROXY_HTTP_ADDR', 'PROXY_TLS'];
assert pod.nodeSelector['kubernetes.io/hostname'] == 'node';
local vol(n) = [v for v in pod.volumes if v.name == n][0];
assert vol('config').hostPath.path == '/storage/cloud/config';
assert vol('data').hostPath.path == '/storage/cloud/data';
assert m.opencloudService.spec.selector == dep.spec.selector.matchLabels;
m
