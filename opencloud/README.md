# opencloud

[OpenCloud](https://docs.opencloud.eu) as a single-replica Deployment and a Service. Secrets are generated
by `opencloud init` on first start into the config directory, so none is passed in. Nothing is a values dump:
it is configured by mixing into hidden fields.

```jsonnet
local opencloud = import 'opencloud/main.libsonnet';

opencloud {
  _config+:: { host: 'cloud.example.com' },
  opencloud+: {
    env+:: { OC_LOG_LEVEL: 'debug' },
    volumes+:: { data: { persistentVolumeClaim: { claimName: 'data' } } },
  },
}
```

| Hidden field of `opencloud` | What |
| --- | --- |
| `env` | Environment as `NAME: value`; an object value is a `valueFrom`. Rendered sorted by name |
| `volumes` | The `config` and `data` pod volumes, emptyDirs by default |
| `container` | The container, for anything else, such as `resources` (a small default is set) |

The rendered objects are `opencloud.deployment` and `opencloud.service`; mix into them for pod-level settings. The Namespace is the
consumer's.

Options are in [config.libsonnet](config.libsonnet), images in [images.libsonnet](images.libsonnet).
