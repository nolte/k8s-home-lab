# Local Mastodon Cluster

Smallest kind setup that runs Mastodon: plain Argo CD, the `cloudnative-pg`
operator, `mastodon-backing` (PostgreSQL, Valkey) and `mastodon`.

There is no ingress and no TLS, and media is stored on local volumes instead
of S3. Mastodon forces HTTPS in production, so the web UI is not usable here;
check the deployment through the API instead.

## Usage

```sh
task platform:recreate-mastodon
```

The Applications read `master` of this repository, so changes must be pushed
before Argo CD sees them.

```sh
kubectl -n mastodon get cluster,pods

kubectl -n mastodon exec deploy/mastodon-web -- \
  tootctl accounts create admin --email admin@mastodon.local --confirmed --role Owner

kubectl -n mastodon port-forward svc/mastodon-web 3000 &
curl -H 'Host: mastodon.local' -H 'X-Forwarded-Proto: https' localhost:3000/api/v1/instance
```
