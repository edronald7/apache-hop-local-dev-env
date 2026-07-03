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

El proyecto `samples` y el entorno `dev` se registran automáticamente al iniciar,
y la conexión de base de datos `postgres-dev` queda disponible dentro de Hop.

---

## Cómo funciona la conexión a PostgreSQL

PostgreSQL **no** forma parte de este compose. Ambos contenedores alcanzan el host
(donde corre el PostgreSQL externo) a través de `host.docker.internal`, que este
compose mapea al gateway del host para Linux.

Las credenciales de la base de datos viven en **un solo** lugar: tu `.env`:

```dotenv
POSTGRES_HOST=host.docker.internal
POSTGRES_PORT=5432
POSTGRES_DB=hop
POSTGRES_USER=hop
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

### Alternativa: compartir una red Docker

Si tu PostgreSQL corre en otro proyecto compose y prefieres conectarte por una red
Docker compartida (por nombre de contenedor) en vez de `host.docker.internal`,
descomenta el bloque `networks:` al final de `docker-compose.yml`, define el nombre
de la red externa y apunta `POSTGRES_HOST` en `.env` al nombre del servicio/contenedor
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

### Agregar pipelines y workflows
Créalos desde la GUI de Hop Web, o coloca archivos `.hpl` / `.hwf` en
`projects/samples/`. Se montan en vivo dentro de ambos contenedores.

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
| `HOP_PROJECT_NAME`  | `samples`               | Proyecto Hop registrado al iniciar       |
| `HOP_ENVIRONMENT_NAME` | `dev`                | Nombre del entorno / archivo de config   |
| `HOP_LOG_LEVEL`     | `Basic`                 | None/Error/Minimal/Basic/Detailed/Debug/Rowlevel |
| `HOP_WEB_PORT`      | `8080`                  | Puerto host para Hop Web                  |
| `HOP_SERVER_PORT`   | `8181`                  | Puerto host para Hop Server              |
| `HOP_SERVER_USER`   | `cluster`               | Usuario auth básica del Hop Server       |
| `HOP_SERVER_PASS`   | `cluster`               | Contraseña auth básica del Hop Server    |
| `POSTGRES_HOST`     | `host.docker.internal`  | Host del PostgreSQL externo              |
| `POSTGRES_PORT`     | `5432`                  | Puerto de PostgreSQL                     |
| `POSTGRES_DB`       | `hop`                   | Nombre de la base de datos               |
| `POSTGRES_USER`     | `hop`                   | Usuario de la base de datos              |
| `POSTGRES_PASSWORD` | `changeme`              | Contraseña de la base de datos           |

---

## Solución de problemas

- **Hop Web muestra una página en blanco** → asegúrate de abrir `/ui`
  (http://localhost:8080/ui).
- **No conecta a PostgreSQL** → verifica que la BD esté corriendo y accesible, que
  los valores de `.env` sean correctos y que re-ejecutaste `./fix-env.sh` tras
  editarlos. En Linux, `host.docker.internal` requiere el mapeo `host-gateway`, ya
  incluido en este compose.
- **Permiso denegado en projects/logs** → las carpetas montadas deben ser escribibles
  por el usuario `hop` del contenedor (uid `1000`). Si tu usuario del host no es uid
  `1000`, ejecuta `sudo chown -R 1000:1000 projects metadata config logs`.

---

## Licencia

[MIT](LICENSE)
