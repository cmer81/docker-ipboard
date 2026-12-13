<div align="center">

# Invision Community Docker image

[![Build](https://github.com/cmer81/docker-ipboard/actions/workflows/docker-publish.yml/badge.svg)](https://github.com/cmer81/docker-ipboard/actions/workflows/docker-publish.yml)
[![Docker Pulls](https://img.shields.io/docker/pulls/cmer81/ipboard)](https://hub.docker.com/r/cmer81/ipboard)
[![Image Size](https://img.shields.io/docker/image-size/cmer81/ipboard/latest)](https://hub.docker.com/r/cmer81/ipboard)
![PHP 8.5](https://img.shields.io/badge/PHP-8.5-777bb4?logo=php&logoColor=white)

A production-ready Nginx + PHP-FPM 8.5 image for running [Invision Community](https://invisioncommunity.com/) (IPS / IP.Board), rebuilt and scanned every day.

[Features](#features) • [Getting started](#getting-started) • [Tags](#image-tags) • [Configuration](#configuration) • [Customization](#customization)

</div>

> [!IMPORTANT]
> Invision Community itself is **not** included: it is commercial software. Download it from your [Invision Community client area](https://invisioncommunity.com/) and mount it into the container. This project is not affiliated with Invision Power Services.

## Features

- **PHP 8.5 on Alpine**, based on the official `php:8.5-fpm-alpine` image, with Nginx and PHP-FPM managed by Supervisor.
- **Everything Invision Community needs**: `gd` (JPEG, WebP, FreeType), `imagick`, `intl`, `mysqli`, `pdo_mysql`, `zip`, `exif`, `bcmath`, `soap`, `imap`, `apcu`, `redis`, the ionCube Loader and more.
- **Daily rebuilds** from a fresh base image so PHP and Alpine security fixes land automatically.
- **Vulnerability gate**: every image is scanned with [Trivy](https://trivy.dev/) and never published with a fixable critical CVE.
- **Configured with environment variables**: PHP settings, PHP-FPM pool sizing and Nginx vhost, no rebuild needed.
- **HTTPS out of the box** with a unique self-signed certificate per container, or your own.
- **Cloudflare-aware**: the real visitor IP is restored from `CF-Connecting-IP`.
- **Hardened PHP**: shell execution functions are disabled and `expose_php` is off.

## Getting started

### Prerequisites

- [Docker](https://docs.docker.com/get-docker/) with Docker Compose
- The Invision Community files, extracted in a local folder (here `./ips`)
- A MySQL 8 or MariaDB database (the example below starts one)

### Run with Docker Compose

Create a `compose.yaml` file:

```yaml
services:
  ipboard:
    image: cmer81/ipboard:8.5
    ports:
      - "80:80"
      - "443:443"
    environment:
      WEB_ALIAS_DOMAIN: forum.example.com
      PHP_DATE_TIMEZONE: Europe/Paris
    volumes:
      - ./ips:/app
    depends_on:
      - db

  db:
    image: mariadb:11
    environment:
      MARIADB_DATABASE: ipboard
      MARIADB_USER: ipboard
      MARIADB_PASSWORD: change-me
      MARIADB_ROOT_PASSWORD: change-me-too
    volumes:
      - db:/var/lib/mysql

volumes:
  db:
```

Then start the stack:

```bash
docker compose up -d
```

Open `http://localhost` and follow the Invision Community installer. When asked for the database, use `db` as the host and the credentials above.

> [!TIP]
> The files in `/app` must be writable by the `application` user (UID/GID `1000`). If the installer reports permission errors, run `chown -R 1000:1000 ./ips` on the host.

### Run with `docker run`

```bash
docker run -d --name ipboard \
  -p 80:80 -p 443:443 \
  -v "$PWD/ips":/app \
  -e WEB_ALIAS_DOMAIN=forum.example.com \
  cmer81/ipboard:8.5
```

### Set up the Invision Community task

Invision Community needs a cron job to run its background tasks, and `crond` is already running in the container: every file found in `/opt/docker/etc/cron` is installed in `/etc/cron.d` at startup. Create a crontab file (here `ipboard.cron`) with the command shown in **AdminCP → System → Advanced Configuration → Tasks**, preceded by the user to run it as:

```cron
* * * * * application php -d memory_limit=-1 -d max_execution_time=0 /app/applications/core/interface/task/task.php <your-task-key>
```

Then mount it into the container:

```yaml
    volumes:
      - ./ips:/app
      - ./ipboard.cron:/opt/docker/etc/cron/ipboard:ro
```

> [!TIP]
> You can also add a job from a derived image with `RUN docker-cronjob '* * * * * application <command>'`.

## Image tags

Images are published on [Docker Hub](https://hub.docker.com/r/cmer81/ipboard) for `linux/amd64`.

| Tag | Description |
|-----|-------------|
| `latest` | Latest build |
| `8.5` | Latest build for PHP 8.5 |
| `8.5.x` (e.g. `8.5.13`) | Latest build for a given PHP patch version |
| `8.5-YYYYMMDD` (e.g. `8.5-20261213`) | Daily build, immutable, useful to pin or roll back |

> [!NOTE]
> `latest`, `8.5` and `8.5.x` move with each daily rebuild. Pin an `8.5-YYYYMMDD` tag if you need a reproducible deployment.

## Configuration

### Web server

| Variable | Description | Default |
|----------|-------------|---------|
| `WEB_ALIAS_DOMAIN` | Nginx `server_name`, space separated. The first domain is used for the self-signed certificate | `*.vm` |
| `WEB_DOCUMENT_ROOT` | Document root | `/app` |
| `WEB_DOCUMENT_INDEX` | Index document | `index.php` |
| `WEB_PHP_SOCKET` | PHP-FPM address | `127.0.0.1:9000` |
| `WEB_PHP_TIMEOUT` | Nginx FastCGI read timeout, in seconds | `600` |
| `SERVICE_NGINX_CLIENT_MAX_BODY_SIZE` | Nginx `client_max_body_size` | `50m` |
| `SERVICE_NGINX_OPTS` | Extra Nginx command-line arguments | *empty* |
| `SERVICE_PHPFPM_OPTS` | Extra PHP-FPM command-line arguments | *empty* |

### PHP

| Variable | PHP setting | Default |
|----------|-------------|---------|
| `PHP_DATE_TIMEZONE` | `date.timezone` | `Europe/Paris` |
| `PHP_MEMORY_LIMIT` | `memory_limit` | `512M` |
| `PHP_MAX_EXECUTION_TIME` | `max_execution_time` | `300` |
| `PHP_POST_MAX_SIZE` | `post_max_size` | `50M` |
| `PHP_UPLOAD_MAX_FILESIZE` | `upload_max_filesize` | `50M` |
| `PHP_DISPLAY_ERRORS` | `display_errors` | `0` |
| `PHP_OPCACHE_MEMORY_CONSUMPTION` | `opcache.memory_consumption` | `128` |
| `PHP_OPCACHE_MAX_ACCELERATED_FILES` | `opcache.max_accelerated_files` | `10000` |
| `PHP_OPCACHE_INTERNED_STRINGS_BUFFER` | `opcache.interned_strings_buffer` | `32` |
| `PHP_OPCACHE_VALIDATE_TIMESTAMPS` | `opcache.validate_timestamps` | PHP default |
| `PHP_OPCACHE_REVALIDATE_FREQ` | `opcache.revalidate_freq` | PHP default |
| `PHP_SENDMAIL_PATH` | `sendmail_path` | PHP default |
| `PHP_DISMOD` | Comma-separated list of extensions to disable, e.g. `redis,amqp` | *empty* |
| `php.<key>` | Any other PHP setting, e.g. `php.max_input_vars=10000` | |

> [!TIP]
> When you raise `PHP_UPLOAD_MAX_FILESIZE` to allow large attachments, raise `PHP_POST_MAX_SIZE` and `SERVICE_NGINX_CLIENT_MAX_BODY_SIZE` too.

### PHP-FPM

The pool runs as the `application` user with `pm = dynamic`.

| Variable | FPM setting | Default |
|----------|-------------|---------|
| `FPM_PM_MAX_CHILDREN` | `pm.max_children` | `5` |
| `FPM_PM_START_SERVERS` | `pm.start_servers` | `2` |
| `FPM_PM_MIN_SPARE_SERVERS` | `pm.min_spare_servers` | `2` |
| `FPM_PM_MAX_SPARE_SERVERS` | `pm.max_spare_servers` | `5` |
| `FPM_MAX_REQUESTS` | `pm.max_requests` | `500` |
| `FPM_PROCESS_IDLE_TIMEOUT` | `pm.process_idle_timeout` | PHP default |
| `FPM_REQUEST_TERMINATE_TIMEOUT` | `request_terminate_timeout` | PHP default |
| `FPM_RLIMIT_FILES` | `rlimit_files` | PHP default |
| `FPM_RLIMIT_CORE` | `rlimit_core` | PHP default |
| `FPM_PROCESS_MAX` | `process.max` (global) | PHP default |
| `fpm.pool.<key>` | Any other pool setting | |
| `fpm.global.<key>` | Any other global setting | |

> [!WARNING]
> The default of 5 PHP workers suits a small community. For a busy forum, increase `FPM_PM_MAX_CHILDREN` (and the spare server settings) according to the memory available.

### HTTPS

On first start, each container generates its own self-signed certificate in `/opt/docker/etc/nginx/ssl`. To use a real certificate, mount both files:

```yaml
    volumes:
      - ./certs/fullchain.pem:/opt/docker/etc/nginx/ssl/server.crt:ro
      - ./certs/privkey.pem:/opt/docker/etc/nginx/ssl/server.key:ro
```

You can also terminate TLS in a reverse proxy (Traefik, Caddy, Cloudflare...) and only expose port `80`.

> [!NOTE]
> The real client IP is read from the `CF-Connecting-IP` header for requests coming from Cloudflare ranges and from `10.0.0.0/8`.

### PHP security

`exec`, `system`, `passthru`, `pcntl_exec`, `popen`, `proc_open` and `shell_exec` are disabled. Invision Community does not need them. To change this list, mount your own `/opt/docker/etc/php/php.ini`: it is loaded after the `php.<key>` variables, so it cannot be overridden by them.

## Customization

### Configuration files

Mount your own files over the defaults to go further than environment variables allow:

| Path | Description |
|------|-------------|
| `/opt/docker/etc/nginx/vhost.conf` | Default HTTP and HTTPS vhosts |
| `/opt/docker/etc/nginx/vhost.common.d/*.conf` | Snippets included in every vhost (rewrites, cache headers, PHP...) |
| `/opt/docker/etc/nginx/vhost.ssl.conf` | TLS settings |
| `/opt/docker/etc/nginx/global.conf` | Global Nginx options |
| `/opt/docker/etc/nginx/ssl/` | `server.crt` and `server.key` |
| `/opt/docker/etc/php/php.ini` | Custom PHP settings, loaded last |
| `/opt/docker/etc/php/fpm/pool.d/application.conf` | PHP-FPM pool |
| `/opt/docker/etc/cron/` | Crontab files (with a user column) installed in `/etc/cron.d` at startup |

### Build the image

```bash
git clone https://github.com/cmer81/docker-ipboard.git
cd docker-ipboard
docker build --pull -t ipboard .
```
