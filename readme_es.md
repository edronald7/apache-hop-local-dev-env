# Apache Hop – Entorno de Desarrollo Local

Un entorno en contenedores para [Apache Hop](https://hop.apache.org/) pensado
para desarrollo local. Diseña y ejecuta **pipelines** y **workflows** desde el
navegador con **Hop Web**, y córrelos de forma headless mediante un **Hop Server**
de larga duración (API REST).

Este proyecto está inspirado en
[apache-airflow-local-dev-env](https://github.com/edronald7/apache-airflow-local-dev-env)
y sigue la misma filosofía: la aplicación corre en Docker, mientras que
**PostgreSQL vive en un proyecto Docker aparte** y se reutiliza desde aquí.

> 🇬🇧 Prefer English? Read [`readme.md`](readme.md).

![GUI de Apache Hop Web diseñando un pipeline](hop.png)

---

## Stack

| Componente  | Imagen                         | Versión | Propósito                                  |
|-------------|--------------------------------|---------|--------------------------------------------|
| Hop Web     | `apache/hop-web`               | 2.18.1  | GUI en navegador para diseñar/ejecutar (puerto `8080`) |
| Hop Server  | `apache/hop`                   | 2.18.1  | Ejecución headless / API REST (puerto `8181`) |
| PostgreSQL  | *proyecto externo*             | —       | Reutilizado, no incluido aquí              |

Se fija Apache Hop **2.18.1** por ser la última versión estable de mantenimiento,
para garantizar reproducibilidad. Puedes cambiarla con `HOP_VERSION` en tu `.env`.

---

## Estructura del repositorio

```
apache-hop-local-dev-env/
├── projects/
│   └── samples/                 # Tu proyecto Hop (pipelines .hpl, workflows .hwf)
├── metadata/
│   └── rdbms/
│       └── postgres-dev.json    # Conexión PostgreSQL lista (usa ${variables})
├── config/
│   └── dev-env.json.example     # Plantilla de config de entorno (variables BD)
├── credentials/                 # Credenciales cloud opcionales (oci/aws/gcp), ignoradas por git
├── logs/                        # Logs del Hop Server
├── .env.example                 # Plantilla de configuración
├── .gitignore
├── fix-env.sh                   # Genera config/<env>-env.json desde tu .env
├── Dockerfile                   # Imagen custom opcional (drivers JDBC/plugins extra)
├── docker-compose.yml
├── readme.md                    # Documentación en inglés
└── readme_es.md                 # Documentación en español (este archivo)
```

---

## Requisitos previos

- Docker + Docker Compose v2
- Un **PostgreSQL** en ejecución y accesible desde tu máquina. El proyecto
  compañero recomendado es
  [postgresql-pgadmin-local-dev-env](https://github.com/edronald7/postgresql-pgadmin-local-dev-env).

---

## Inicio rápido

```bash
# 1. Clonar
git clone https://github.com/edronald7/apache-hop-local-dev-env.git
cd apache-hop-local-dev-env

# 2. Crear tu .env y generar la config de entorno de Hop
cp .env.example .env
#    edita .env -> pon tu host / db / usuario / contraseña de PostgreSQL
./fix-env.sh

# 3. Levantar
docker compose up -d
```

Luego abre:

- **Hop Web GUI** → http://localhost:8080/ui
- **Hop Server** → http://localhost:8181 (auth básica, por defecto `cluster` / `cluster`)

El proyecto `local` (montado desde `projects/samples/`) y el entorno `dev` se
registran automáticamente al iniciar, y la conexión `postgres-dev` queda disponible
dentro de Hop. **En Hop Web, asegúrate de que el proyecto activo (selector arriba a
la izquierda) sea `local`** — la imagen también trae un proyecto `samples` de
ejemplo; no los confundas: tus archivos están bajo `local`.

---

## Cómo funciona la conexión a PostgreSQL

PostgreSQL **no** forma parte de este compose — corre en un proyecto Docker aparte.
Ambos servicios de Hop **se unen a la red Docker de ese proyecto** (`POSTGRES_NETWORK`)
y se conectan a PostgreSQL por su nombre de servicio (`POSTGRES_HOST=postgres`). En
Linux este es el camino fiable: la ruta `host.docker.internal` suele estar bloqueada
por el firewall del host (p.ej. firewalld en Fedora).

Las credenciales de la base de datos viven en **un solo** lugar: tu `.env`:

```dotenv
POSTGRES_NETWORK=postgresql-17_default   # docker network ls -> la red de postgres
POSTGRES_HOST=postgres                   # nombre del servicio/contenedor de postgres
POSTGRES_PORT=5432
POSTGRES_DB=hop_db
POSTGRES_USER=hop_user
POSTGRES_PASSWORD=changeme
```

`fix-env.sh` vuelca esos valores en `config/dev-env.json` (la config de *entorno*
de Hop), de modo que la conexión pre-construida `metadata/rdbms/postgres-dev.json`
—que referencia `${POSTGRES_HOST}`, `${POSTGRES_PORT}`, etc.— se resuelve sola.

> **¿Por qué un archivo aparte y no simples env vars del contenedor?** Apache Hop
> **no** lee las variables de entorno del SO como variables `${...}`
> ([apache/hop#3634](https://github.com/apache/hop/issues/3634)). El archivo de
> config de entorno, apuntado por `HOP_ENVIRONMENT_CONFIG_FILE_NAME_PATHS`, es el
> mecanismo que realmente inyecta esas variables en Hop. Como ese archivo lleva la
> contraseña de la BD está en `.gitignore`, así que `fix-env.sh` lo regenera desde
> `.env`. **Re-ejecuta `./fix-env.sh` cada vez que cambies los valores `POSTGRES_*`
> en `.env`.**

### Alternativa: usar host.docker.internal (Docker Desktop)

En Docker Desktop de macOS/Windows puedes saltarte la red compartida: comenta el
bloque `networks:` al final de `docker-compose.yml`, quita/comenta `POSTGRES_NETWORK`
en `.env` y pon `POSTGRES_HOST=host.docker.internal` (el mapeo `extra_hosts` ya está
puesto). Esto **no** funciona en Fedora por defecto porque firewalld bloquea el
tráfico contenedor→host.
de postgres.

---

## Tareas comunes

```bash
# Ver logs
docker compose logs -f hop-web
docker compose logs -f hop-server

# Reiniciar tras cambiar .env (re-ejecuta fix-env.sh si cambiaste variables de BD)
docker compose down && docker compose up -d

# Detener todo
docker compose down
```

### Agregar pipelines, workflows y archivos de datos
Crea pipelines/workflows desde la GUI de Hop Web, o coloca archivos `.hpl` / `.hwf`
en `projects/samples/` (la raíz del proyecto `local`). Pon los **archivos de datos**
a procesar en `projects/samples/data/` — dentro de Hop aparecen en `/project/data/`,
así que referéncialos como `${PROJECT_HOME}/data/tuarchivo.csv`. Todo se monta en
vivo dentro de ambos contenedores.

### Ejecutar un pipeline en el Hop Server
Usa la GUI de Hop Web (**Run → Hop Server**) o la API REST. Apunta Hop Web al
servidor con host `hop-server`, puerto `8181` y las credenciales de `.env`.

### Drivers JDBC / plugins extra
Hop ya incluye el driver de PostgreSQL. Si necesitas otros, revisa el `Dockerfile`
y cambia el servicio `hop-web` a `build:` (instrucciones dentro del archivo).

---

## Referencia de configuración (`.env`)

| Variable            | Por defecto             | Descripción                              |
|---------------------|-------------------------|------------------------------------------|
| `HOP_VERSION`       | `2.18.1`                | Tag de la imagen de Apache Hop           |
| `HOP_PROJECT_NAME`  | `local`                 | Proyecto Hop registrado al iniciar (evita `samples`/`default`) |
| `HOP_ENVIRONMENT_NAME` | `dev`                | Nombre del entorno / archivo de config   |
| `HOP_LOG_LEVEL`     | `Basic`                 | None/Error/Minimal/Basic/Detailed/Debug/Rowlevel |
| `HOP_WEB_PORT`      | `8080`                  | Puerto host para Hop Web                  |
| `HOP_SERVER_PORT`   | `8181`                  | Puerto host para Hop Server              |
| `HOP_SERVER_USER`   | `cluster`               | Usuario auth básica del Hop Server       |
| `HOP_SERVER_PASS`   | `cluster`               | Contraseña auth básica del Hop Server    |
| `POSTGRES_NETWORK`  | `postgresql-17_default` | Red Docker externa donde vive el contenedor postgres |
| `POSTGRES_HOST`     | `postgres`              | Nombre del servicio/contenedor de postgres en esa red |
| `POSTGRES_PORT`     | `5432`                  | Puerto de PostgreSQL                     |
| `POSTGRES_DB`       | `hop_db`                | Nombre de la base de datos               |
| `POSTGRES_USER`     | `hop_user`              | Usuario de la base de datos              |
| `POSTGRES_PASSWORD` | `changeme`              | Contraseña de la base de datos           |

---

## Solución de problemas

- **Hop Web muestra una página en blanco** → asegúrate de abrir `/ui`
  (http://localhost:8080/ui).
- **No veo mi proyecto / archivos de datos** → el proyecto activo en Hop Web debe ser
  `local`, no el `samples` incorporado. La imagen trae su propio proyecto `samples`;
  si nombras el tuyo `samples` queda ensombrecido y tu montaje `/project` se ignora.
- **No conecta a PostgreSQL** → revisa `docker network ls` y confirma que
  `POSTGRES_NETWORK` coincida con la red del contenedor postgres, y que `POSTGRES_HOST`
  sea su nombre de servicio. Prueba la conectividad:
  `docker exec hop-web bash -c '(exec 3<>/dev/tcp/postgres/5432) && echo OK'`.
  Re-ejecuta `./fix-env.sh` tras cambiar cualquier `POSTGRES_*` en `.env`.
- **Conecta pero no hay tablas** → Hop **no** crea el esquema por sí solo. Las tablas
  aparecen solo al ejecutar un pipeline/workflow que escriba en ellas (p.ej. un
  transform *Table output*, o una acción *Execute SQL* con tu DDL).
- **Permiso denegado en projects/logs** → las carpetas montadas deben ser escribibles
  por el usuario `hop` del contenedor (uid `1000`). Si tu usuario del host no es uid
  `1000`, ejecuta `sudo chown -R 1000:1000 projects metadata config logs`.

---

## Licencia

[MIT](LICENSE)
