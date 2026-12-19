# opencloud

[OpenCloud](https://docs.opencloud.eu) as a single-replica Deployment and a Service. Secrets are generated
by `opencloud init` on first start into the config directory, so none is passed in. Nothing is a values dump:
it is configured by mixing into hidden fields.

```jsonnet
local opencloud = import 'opencloud/main.libsonnet';

opencloud {
  _config+:: { url: 'https://cloud.example.com', hostPath: '/storage/cloud', nodeName: 'node' },
  opencloud_env+:: { OC_LOG_LEVEL: 'debug' },
  pod_spec+:: { tolerations: [] },
}
```

| Hidden field | What |
| --- | --- |
| `opencloud_env` | Environment as `NAME: value`; an object value is a `valueFrom`. Rendered sorted by name |
| `volumes` | The `config` and `data` directories and their pod volumes (hostPath or emptyDir) |
| `opencloud_container` | The container, for anything else |
| `pod_spec` | Pod spec without containers and volumes |

Options are in [config.libsonnet](config.libsonnet), images in [images.libsonnet](images.libsonnet).
