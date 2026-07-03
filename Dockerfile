# =============================================================================
# Optional custom Hop Web image
# =============================================================================
# The default docker-compose.yml uses the official `apache/hop-web` image, which
# already bundles the most common JDBC drivers (PostgreSQL included).
#
# Use this Dockerfile only if you need EXTRA JDBC drivers or plugins that are not
# shipped with Hop. To enable it, replace in docker-compose.yml:
#
#     image: apache/hop-web:${HOP_VERSION:-2.18.1}
#
# with:
#
#     build:
#       context: .
#       args:
#         HOP_VERSION: ${HOP_VERSION:-2.18.1}
#
# Then rebuild with:  docker compose up -d --build
# =============================================================================
ARG HOP_VERSION=2.18.1
FROM apache/hop-web:${HOP_VERSION}

# Hop looks up JDBC drivers in /opt/hop/lib/jdbc
# Add extra drivers by dropping the .jar files in ./drivers and uncommenting:
#
# COPY drivers/*.jar /opt/hop/lib/jdbc/

# Add extra Hop plugins under /opt/hop/plugins if needed:
#
# COPY plugins/ /opt/hop/plugins/
