# Apache Hop – Local Development Environment

A containerized [Apache Hop](https://hop.apache.org/) setup for local development.
Design and run **pipelines** and **workflows** from your browser with **Hop Web**,
and execute them headlessly through a long-lived **Hop Server** (REST API).

This project is inspired by
[apache-airflow-local-dev-env](https://github.com/edronald7/apache-airflow-local-dev-env)
and follows the same philosophy: the application runs in Docker, while
**PostgreSQL lives in a separate Docker project** and is reused from here.

> 🇪🇸 ¿Prefieres español? Lee [`readme_es.md`](readme_es.md).

![Apache Hop Web GUI designing a pipeline](hop.png)

---

## Stack

| Component   | Image                          | Version | Purpose                                   |
|-------------|--------------------------------|---------|-------------------------------------------|
| Hop Web     | `apache/hop-web`               | 2.18.1  | Browser GUI to design & run (port `8080`) |
| Hop Server  | `apache/hop`                   | 2.18.1  | Headless execution / REST API (port `8181`) |
| PostgreSQL  | *external project*             | —       | Reused, not included here                 |

Apache Hop **2.18.1** is pinned as the latest stable maintenance release for
reproducibility. Change it via `HOP_VERSION` in your `.env`.

---

## Repository structure

```
apache-hop-local-dev-env/
├── projects/
│   └── samples/                 # Your Hop project (pipelines .hpl, workflows .hwf)
├── metadata/
│   └── rdbms/
│       └── postgres-dev.json    # Ready-made PostgreSQL connection (uses ${vars})
├── config/
│   └── dev-env.json.example     # Environment config template (DB variables)
├── credentials/                 # Optional cloud creds (oci/aws/gcp), git-ignored
├── logs/                        # Hop Server logs
├── .env.example                 # Configuration template
├── .gitignore
├── fix-env.sh                   # Renders config/<env>-env.json from your .env
├── Dockerfile                   # Optional custom image (extra JDBC drivers/plugins)
├── docker-compose.yml
├── readme.md                    # English documentation (this file)
└── readme_es.md                 # Spanish documentation
```

---

## Prerequisites

- Docker + Docker Compose v2
- A running **PostgreSQL** reachable from your machine. The recommended companion
  project is
  [postgresql-pgadmin-local-dev-env](https://github.com/edronald7/postgresql-pgadmin-local-dev-env).

---

## Quick start

```bash
# 1. Clone
git clone https://github.com/edronald7/apache-hop-local-dev-env.git
cd apache-hop-local-dev-env

# 2. Create your .env and render the Hop environment config
cp .env.example .env
#    edit .env -> set your PostgreSQL host / db / user / password
./fix-env.sh

# 3. Start
docker compose up -d
```

Then open:

- **Hop Web GUI** → http://localhost:8080/ui
- **Hop Server** → http://localhost:8181 (Basic auth, default `cluster` / `cluster`)

The `local` project (mounted from `projects/samples/`) and the `dev` environment
are registered automatically on startup, and the `postgres-dev` database connection
is available inside Hop. **In Hop Web, make sure the active project (top-left
selector) is `local`** — the image also ships a bundled `samples` project, so don't
confuse them: your files live under `local`.

---

## How the PostgreSQL connection works

PostgreSQL is **not** part of this compose file — it runs in a separate Docker
project. Both hop services **join that project's Docker network** (`POSTGRES_NETWORK`)
and connect to PostgreSQL by its service name (`POSTGRES_HOST=postgres`). On Linux
this is the reliable path: the `host.docker.internal` route is usually blocked by
the host firewall (e.g. firewalld on Fedora).

The database credentials live in **one** place — your `.env`:

```dotenv
POSTGRES_NETWORK=postgresql-17_default   # docker network ls -> the postgres net
POSTGRES_HOST=postgres                   # the postgres service/container name
POSTGRES_PORT=5432
POSTGRES_DB=hop_db
POSTGRES_USER=hop_user
POSTGRES_PASSWORD=changeme
```

`fix-env.sh` renders those values into `config/dev-env.json` (the Hop *environment*
config), so the pre-built connection `metadata/rdbms/postgres-dev.json` — which
references `${POSTGRES_HOST}`, `${POSTGRES_PORT}`, etc. — resolves automatically.

> **Why a separate file and not plain container env vars?** Apache Hop does **not**
> read OS environment variables as `${...}` variables
> ([apache/hop#3634](https://github.com/apache/hop/issues/3634)). The environment
> config file, pointed to by `HOP_ENVIRONMENT_CONFIG_FILE_NAME_PATHS`, is the
> mechanism that actually feeds those variables into Hop. Because that file carries
> the DB password it is git-ignored, so `fix-env.sh` regenerates it from `.env`.
> **Re-run `./fix-env.sh` whenever you change the `POSTGRES_*` values in `.env`.**

### Using host.docker.internal instead (Docker Desktop)

On macOS/Windows Docker Desktop you can skip the shared network: comment out the
`networks:` block at the bottom of `docker-compose.yml`, remove/comment
`POSTGRES_NETWORK` in `.env`, and set `POSTGRES_HOST=host.docker.internal` (the
`extra_hosts` mapping is already in place). This does **not** work on Fedora by
default because firewalld blocks container→host traffic.

---

## Common tasks

```bash
# Follow logs
docker compose logs -f hop-web
docker compose logs -f hop-server

# Restart after changing .env (re-run fix-env.sh first if DB vars changed)
docker compose down && docker compose up -d

# Stop everything
docker compose down
```

### Adding pipelines, workflows & data files
Create pipelines/workflows from the Hop Web GUI, or drop `.hpl` / `.hwf` files into
`projects/samples/` (the `local` project root). Put **data files** to process under
`projects/samples/data/` — inside Hop they appear at `/project/data/`, so reference
them as `${PROJECT_HOME}/data/yourfile.csv`. Everything is mounted live into both
containers.

### Running a pipeline on the Hop Server
Use the Hop Web GUI (**Run → Hop Server**) or the REST API. Point Hop Web at the
server using host `hop-server`, port `8181`, with the credentials from `.env`.

### Extra JDBC drivers / plugins
Hop already bundles the PostgreSQL driver. If you need others, see `Dockerfile`
and switch the `hop-web` service to `build:` (instructions inside the file).

---

## Configuration reference (`.env`)

| Variable            | Default                 | Description                              |
|---------------------|-------------------------|------------------------------------------|
| `HOP_VERSION`       | `2.18.1`                | Apache Hop image tag                     |
| `HOP_PROJECT_NAME`  | `local`                 | Hop project registered on startup (avoid `samples`/`default`) |
| `HOP_ENVIRONMENT_NAME` | `dev`                | Hop environment name / config file       |
| `HOP_LOG_LEVEL`     | `Basic`                 | None/Error/Minimal/Basic/Detailed/Debug/Rowlevel |
| `HOP_WEB_PORT`      | `8080`                  | Host port for Hop Web                    |
| `HOP_SERVER_PORT`   | `8181`                  | Host port for Hop Server                 |
| `HOP_SERVER_USER`   | `cluster`               | Hop Server Basic-auth user               |
| `HOP_SERVER_PASS`   | `cluster`               | Hop Server Basic-auth password           |
| `POSTGRES_NETWORK`  | `postgresql-17_default` | External Docker network the postgres container is on |
| `POSTGRES_HOST`     | `postgres`              | PostgreSQL service/container name on that network |
| `POSTGRES_PORT`     | `5432`                  | PostgreSQL port                          |
| `POSTGRES_DB`       | `hop_db`                | Database name                            |
| `POSTGRES_USER`     | `hop_user`              | Database user                            |
| `POSTGRES_PASSWORD` | `changeme`              | Database password                        |

---

## Troubleshooting

- **Hop Web shows a blank page** → make sure you open `/ui` (http://localhost:8080/ui).
- **I don't see my project / data files** → the active project in Hop Web must be
  `local`, not the bundled `samples`. The image ships its own `samples` project; if
  you name yours `samples` it is shadowed and your `/project` mount is ignored.
- **Cannot connect to PostgreSQL** → check `docker network ls` and confirm
  `POSTGRES_NETWORK` matches the network the postgres container is on, and
  `POSTGRES_HOST` matches its service name. Verify reachability:
  `docker exec hop-web bash -c '(exec 3<>/dev/tcp/postgres/5432) && echo OK'`.
  Re-run `./fix-env.sh` after editing any `POSTGRES_*` value in `.env`.
- **Connected but no tables** → Hop does **not** create the schema by itself. Tables
  appear only when you run a pipeline/workflow that writes to them (e.g. a *Table
  output* transform, or an *Execute SQL* action with your DDL).
- **Permission denied on projects/logs** → the mounted folders must be writable by
  the container `hop` user (uid `1000`). If your host user is not uid `1000`, run
  `sudo chown -R 1000:1000 projects metadata config logs`.

---

## License

[MIT](LICENSE)
