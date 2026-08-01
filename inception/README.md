*This project has been created as part of the 42 curriculum by quenalla.*

# Inception

## Description

Inception is a sysadmin project about Docker. The goal is to build a small web
infrastructure by hand, with three services each running in its own container,
all glued together with Docker Compose inside a virtual machine.

The three services are:

- **NGINX** — the only way in. It listens on port 443 (HTTPS only) and forwards
  PHP requests to WordPress.
- **WordPress + php-fpm** — runs the actual website. No web server inside, just
  php-fpm executing the PHP.
- **MariaDB** — the database that stores everything (posts, users, comments).

Two named volumes keep the data (the database and the website files), and a
private Docker network connects the containers. Only port 443 is reachable from
outside.

Everything is built from my own Dockerfiles, starting from Debian — no
ready-made images pulled from Docker Hub.

## Instructions

You need a Linux VM with `docker`, `docker compose`, `make` and sudo rights.

```bash
git clone <repo> inception && cd inception

# 1. create the env file (not in the repo) and put your login in it
cp srcs/.env.example srcs/.env      # then edit LOGIN and DOMAIN_NAME

# 2. create the secret files (see DEV_DOC.md for what goes in them)
mkdir -p secrets
# fill db_root_password.txt, db_password.txt, credentials.txt

# 3. make the domain point to localhost
make hosts

# 4. build and start everything
make
```

Then open `https://quenalla.42.fr` in a browser (in the VM) and accept the
self-signed certificate warning.

Other useful commands: `make down`, `make re`, `make ps`, `make logs`.

More details in [USER_DOC.md](USER_DOC.md) and [DEV_DOC.md](DEV_DOC.md).

## Resources

Docker docs were my main source, plus the doc of each service:

- Docker & Compose — https://docs.docker.com/
- Dockerfile best practices — https://docs.docker.com/build/building/best-practices/
- Docker secrets in Compose — https://docs.docker.com/compose/how-tos/use-secrets/
- NGINX SSL and FastCGI modules — https://nginx.org/en/docs/
- php-fpm pool config — https://www.php.net/manual/en/install.fpm.php
- MariaDB Knowledge Base (`mysql_install_db`, `--init-file`)
- WP-CLI commands — https://developer.wordpress.org/cli/commands/
- The "PID 1 zombie reaping" article by Phusion (why `init: true` matters)

### How I used AI

I used AI on a few specific things:

- To review my entrypoint scripts and spot what the subject forbids (background
  processes, infinite loops, bad PID 1 handling). That's how I ended up using
  `--init-file` for the MariaDB setup instead of starting a server in the
  background.
- To understand why `fastcgi_param HTTPS on;` is needed when TLS is terminated
  in a different container (without it WordPress loops on redirects).
- To help proofread this documentation.

Everything I kept, I tested myself and can explain. I didn't paste anything I
don't understand.

## Project description — a few technical choices

**Why Docker here.** Each service is isolated in its own container with only
what it needs. The whole thing is described in `docker-compose.yml`, so it can
be wiped and rebuilt with one command. All images are built from
`debian:bookworm` — the penultimate stable Debian (current stable is `trixie`),
as the subject asks. No `latest` tag anywhere.

**One process per container.** Every entrypoint ends with `exec` so the service
becomes PID 1 and receives Docker signals directly. `init: true` adds a tiny
init to clean up zombies. No `tail -f`, no `sleep infinity`, no daemon in the
background.

**Config generated at runtime.** The TLS certificate is created by openssl when
the nginx container starts, and the domain name is injected into the nginx conf
with `envsubst`. So nothing sensitive or login-specific is baked into an image.

### The four comparisons the subject asks for

**Virtual Machine vs Docker.** A VM emulates a whole machine: it boots its own
kernel and its own full OS. Strong isolation, but heavy (gigabytes, slow to
boot). A container is just a group of processes running on the host's kernel,
isolated by kernel features. No guest OS, so it's tiny and starts instantly. The
trade-off: weaker isolation and it can only run software compatible with the
host kernel — which is exactly why this project runs inside a VM. Short version:
VMs isolate machines, containers isolate applications.

**Secrets vs Environment Variables.** Env variables are fine for
non-confidential config (domain name, database name, usernames) — that's what my
`.env` holds. But they're a bad place for passwords: they show up in `docker
inspect`, leak into logs, and are visible to every process. Docker secrets are
mounted as files under `/run/secrets/`, in memory, only read by what actually
opens them. So my four passwords live in `secrets/`, everything else in `.env`.
Both are git-ignored.

**Docker Network vs Host Network.** With host networking there's no isolation:
the container shares the host's network and every port is exposed — MariaDB's
3306 would be open to the world. I use a private bridge network instead. Docker
gives each container its own IP and an internal DNS, so nginx just talks to
`wordpress:9000` and WordPress to `mariadb:3306` by name. Only what I put in
`ports:` (here, 443) reaches the host. That's the security the subject wants:
nginx is the single entry point.

**Docker Volumes vs Bind Mounts.** A bind mount attaches a raw host path to a
container — simple, but tied to the host layout and Docker doesn't manage its
lifecycle. A named volume is a real Docker object: it has a name, shows up in
`docker volume ls`, and survives `docker compose down`. That's what makes the
data persist. The subject wants named volumes stored in `/home/login/data`, so I
declare them with `driver_opts` pointing there — still real named volumes, just
with a pinned location.
