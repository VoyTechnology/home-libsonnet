# opencloud

[OpenCloud](https://docs.opencloud.eu) as a single-replica Deployment and a Service. Secrets are generated
by `opencloud init` on first start into the config directory, so none is passed in. Nothing is a values dump:
it is configured by mixing into hidden fields.

```jsonnet
local opencloud = import 'opencloud/main.libsonnet';

opencloud {
  _config+:: { url: 'https://cloud.example.com' },
  opencloud_env+:: { OC_LOG_LEVEL: 'debug' },
  opencloud_volumes+:: { data: { persistentVolumeClaim: { claimName: 'data' } } },
}
```

| Hidden field | What |
| --- | --- |
| `opencloud_env` | Environment as `NAME: value`; an object value is a `valueFrom`. Rendered sorted by name |
| `opencloud_volumes` | The `config` and `data` pod volumes, emptyDirs by default |
| `opencloud_container` | The container, for anything else |

The rendered objects are `deployment` and `service`; mix into them for pod-level settings. The Namespace is the
consumer's.

Options are in [config.libsonnet](config.libsonnet), images in [images.libsonnet](images.libsonnet).
