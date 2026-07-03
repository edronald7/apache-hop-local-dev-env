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

The `samples` project and the `dev` environment are registered automatically on
startup, and the `postgres-dev` database connection is available inside Hop.

---

## How the PostgreSQL connection works

PostgreSQL is **not** part of this compose file. Both containers reach the host
(where the external PostgreSQL runs) through `host.docker.internal`, which this
compose maps to the host gateway for Linux.

The database credentials live in **one** place — your `.env`:

```dotenv
POSTGRES_HOST=host.docker.internal
POSTGRES_PORT=5432
POSTGRES_DB=hop
POSTGRES_USER=hop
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

### Sharing a Docker network instead

If your PostgreSQL runs in another compose project and you prefer to connect over
a shared Docker network (by container name) instead of `host.docker.internal`,
uncomment the `networks:` block at the bottom of `docker-compose.yml`, set the
external network name, and point `POSTGRES_HOST` in `.env` to the postgres
service/container name.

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

### Adding pipelines & workflows
Create them from the Hop Web GUI, or drop `.hpl` / `.hwf` files into
`projects/samples/`. They are mounted live into both containers.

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
| `HOP_PROJECT_NAME`  | `samples`               | Hop project registered on startup        |
| `HOP_ENVIRONMENT_NAME` | `dev`                | Hop environment name / config file       |
| `HOP_LOG_LEVEL`     | `Basic`                 | None/Error/Minimal/Basic/Detailed/Debug/Rowlevel |
| `HOP_WEB_PORT`      | `8080`                  | Host port for Hop Web                    |
| `HOP_SERVER_PORT`   | `8181`                  | Host port for Hop Server                 |
| `HOP_SERVER_USER`   | `cluster`               | Hop Server Basic-auth user               |
| `HOP_SERVER_PASS`   | `cluster`               | Hop Server Basic-auth password           |
| `POSTGRES_HOST`     | `host.docker.internal`  | External PostgreSQL host                 |
| `POSTGRES_PORT`     | `5432`                  | PostgreSQL port                          |
| `POSTGRES_DB`       | `hop`                   | Database name                            |
| `POSTGRES_USER`     | `hop`                   | Database user                            |
| `POSTGRES_PASSWORD` | `changeme`              | Database password                        |

---

## Troubleshooting

- **Hop Web shows a blank page** → make sure you open `/ui` (http://localhost:8080/ui).
- **Cannot connect to PostgreSQL** → confirm the DB is running and reachable, that
  `.env` values are correct, and that you re-ran `./fix-env.sh` after editing them.
  On Linux, `host.docker.internal` requires the `host-gateway` mapping already set
  in this compose.
- **Permission denied on projects/logs** → the mounted folders must be writable by
  the container `hop` user (uid `1000`). If your host user is not uid `1000`, run
  `sudo chown -R 1000:1000 projects metadata config logs`.

---

## License

[MIT](LICENSE)
