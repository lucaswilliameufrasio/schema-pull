# composer:2 ships pdo_sqlite only. Reliese needs pdo_pgsql and pdo_mysql
# to read Postgres, MySQL, and MariaDB.
FROM composer:2

USER root
RUN apk add --no-cache libpq postgresql-dev \
    && docker-php-ext-install pdo_pgsql pdo_mysql \
    && apk del postgresql-dev
