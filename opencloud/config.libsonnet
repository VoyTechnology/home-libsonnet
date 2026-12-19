{
  _config+:: {
    namespace: 'opencloud',
    // Render the Namespace too. Leave off for namespaces managed elsewhere.
    createNamespace: false,

    // Name of the Deployment and Service. The selector is immutable, never change it.
    name: 'opencloud',

    // The public URL of the instance, without a trailing slash, e.g. https://cloud.example.com.
    url: 'https://cloud.example.com',

    replicas: 1,

    // Directory on the node that holds `config` (generated secrets) and `data` (files and
    // metadata). Without it both are emptyDirs and everything is lost with the pod.
    hostPath: null,
    // Pin the pod to this node, which the hostPath needs.
    nodeName: null,

    // Container resources. Empty leaves them unset.
    resources: {},
  },
}
