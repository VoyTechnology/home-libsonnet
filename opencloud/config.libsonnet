{
  _config+:: {
    namespace: 'opencloud',

    // Name of the Deployment and Service. The selector is immutable, never change it.
    name: 'opencloud',

    // The public URL of the instance, without a trailing slash, e.g. https://cloud.example.com.
    url: 'https://cloud.example.com',

    replicas: 1,
  },
}
