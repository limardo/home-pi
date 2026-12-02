# datastores

Installs the shared databases: a three-instance PostgreSQL cluster (CloudNativePG) with nightly backups to NFS. It needs [addons](../addons/), which installs the operator.

## Configure

Create `values.local.yaml`:

```yaml
global:
  nfs:
    server: 192.168.x.x

postgresql:
  backup:
    nfsPath: /path/to/backups/postgresql   # one folder per day, one .sql.gz per database
```

The path must contain a `backups` folder. Schedule and number of backups kept (at least 3) are `postgresql.backup.schedule` and `postgresql.backup.retention` in `charts/postgresql/values.yaml`; a failed run never removes complete backups.

## Deploy

```bash
moon run datastores:template
moon run datastores:deploy
```

Apps connect to `postgresql-rw.datastores.svc:5432`.

## Day to day

- **Give an app a database**: declare it in the app's own chart, with a CNPG `DatabaseRole` and `Database` in the `datastores` namespace (see `apps/templates/_servarr.tpl`). A user can only reach databases named after one of its roles. Extensions loaded as image volumes (`postgresql.extensions`, today pgvector and VectorChord) are created per database in the `Database` CR.
- **Open a SQL shell**:

  ```bash
  kubectl -n datastores exec -it postgresql-1 -- psql
  ```

- **Restore a database** from a dump on the NFS share; the dump drops and recreates its objects:

  ```bash
  gunzip -c <db>.sql.gz | kubectl -n datastores exec -i <primary pod> -c postgres -- psql -v ON_ERROR_STOP=1 -d <db>
  ```

  The primary is the pod with `role=primary`: `kubectl -n datastores get pods -l role=primary`. A large dump piped through `kubectl exec -i` can be cut off halfway, leaving the data without indexes: copy it into the pod's `/run` with `kubectl cp` and restore from there, adding `--single-transaction`.
