# Local Mastodon Cluster

Smallest kind setup that runs Mastodon: plain Argo CD, the `cloudnative-pg`
operator, `mastodon-backing` (PostgreSQL, Valkey, media volumes, TLS proxy)
and `mastodon`. No seed job, no screenplay workflow, no ingress controller,
no S3.

```sh
task platform:recreate-mastodon
```

Setup steps and access to the web UI:
[src/applications/mastodon/README.md](../../applications/mastodon/README.md).
