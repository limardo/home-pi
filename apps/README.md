# apps

Installs self-hosted apps: radarr, sonarr, lidarr, prowlarr, configarr, flaresolverr, transmission, slskd, soulsync, immich, vaultwarden, netbird and authelia. It needs [addons](../addons/) and [datastores](../datastores/): the *arr apps, immich, vaultwarden, netbird and authelia store their data in the shared PostgreSQL. Authelia is the single sign-on provider: radarr and vaultwarden need it enabled, since they read their `<app>-oidc` Secret from it.

## Configure

Create `values.local.yaml` with the NFS folders of each app:

```yaml
global:
  nfs:
    server: 192.168.x.x

radarr:
  nfs:
    config:
      path: /path/to/radarr
    movies:
      path: /path/to/movies
    downloads:
      path: /path/to/downloads
# sonarr (tv), lidarr (music) and prowlarr (config only) follow the same shape

slskd:
  nfs:
    downloadsPath: /path/to/downloads

soulsync:
  nfs:
    downloadsPath: /path/to/downloads
    musicPath: /path/to/music

transmission:
  nfs:
    configPath: /path/to/transmission
    downloadsPath: /path/to/downloads

immich:
  nfs:
    libraryPath: /path/to/photo/immich   # create it owned by 1000:1000

vaultwarden:
  hostnames:
    - vault.example.com                 # HTTPS only: the web vault needs WebCrypto
  nfs:
    dataPath: /path/to/vaultwarden      # owned by 1000:1000
  admin:
    allowedNetworks:
      - 192.168.x.0/24                  # networks allowed on /admin

netbird:
  hostnames:
    - vpn.example.com                   # public: peers, dashboard and OIDC issuer
  stun:
    loadBalancerIP: 192.168.x.x         # forward UDP 3478 here from the router
  mcp:
    allowedNetworks:
      - 192.168.x.0/24

authelia:
  hostnames:
    - auth.example.com                  # the portal; the session cookie goes on its parent domain
  nfs:
    usersPath: /path/to/authelia        # holds users.yml, owned by 1000:1000
  oidc:
    clients:
      radarr:
        redirectUris:
          - https://radarr.example.com/signin-oidc
      # one entry per client in values.yaml

configarr:
  downloadClient:
    host: transmission.apps.svc.cluster.local   # download client used by radarr, sonarr and prowlarr
    remotePath: /downloads/                     # mapped to the local downloads folder
  repos:
    path: /path/to/configarr           # git cache of TRaSH Guides
```

## Secrets

Create these in the `apps` namespace before deploying. Write each one's keys in an env file (`KEY=value`, one per line) outside the repository, so the values stay out of your shell history:

| Secret | Keys |
|---|---|
| `slskd-secrets` | `SLSKD_SLSK_USERNAME`, `SLSKD_SLSK_PASSWORD`, `SLSKD_USERNAME`, `SLSKD_PASSWORD`, `SLSKD_API_KEY` |
| `jellyfin-apikey` | `token`: an API key created in Jellyfin |
| `vaultwarden-admin` | `token`: an Argon2 hash from `vaultwarden hash --preset owasp` |
| `netbird-setup-key` | `setupKey`: a one-off setup key for the routing peer, needed only for its first registration |
| `authelia-smtp` | `user`, `password`: the SMTP account Authelia sends mail from |

```bash
kubectl create namespace apps
kubectl -n apps create secret generic slskd-secrets --from-env-file=<file>
kubectl -n apps create secret generic jellyfin-apikey --from-env-file=<file>
kubectl -n apps create secret generic vaultwarden-admin --from-env-file=<file>
kubectl -n apps create secret generic netbird-setup-key --from-env-file=<file>
kubectl -n apps create secret generic authelia-smtp --from-env-file=<file>
```

Optional: `configarr-secrets`, with a `secrets.yml` key for the parts of the prowlarr configuration that are not in `charts/configarr/files/`. Without it, those parts are left as they are.

API keys and database passwords, the Transmission RPC password (`transmission-rpc`, keys `USER`/`PASS`), the NetBird and Authelia keys and each OIDC client's secret (`<client>-oidc`) are generated on the first install and kept across upgrades.

## Deploy

```bash
moon run apps:template
moon run apps:deploy
```

## Day to day

- **Read an app's API key**:

  ```bash
  kubectl -n apps get secret radarr-apikey -o jsonpath='{.data.token}' | base64 -d
  ```

- **Change the *arr configuration** (quality profiles, custom formats, download client, indexers): edit the files in `charts/configarr/files/`, build and update. configarr applies them every night; to apply them now:

  ```bash
  kubectl -n apps create job configarr-now --from=cronjob/configarr
  ```

- **Upgrade TRaSH Guides**: change `trashRevision` in `charts/configarr/values.yaml`, then build and update.
- **Backups**: the *arr data lives in PostgreSQL and is covered by the nightly SQL dump of [datastores](../datastores/); their own weekly backups hold only `config.xml`, which the chart rebuilds.
- **Remove the project**: `destroy` keeps the *arr databases in datastores, as well as the volumes.
