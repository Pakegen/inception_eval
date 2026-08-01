# DEV_DOC — Developer guide

How to set the project up from nothing, build it, and manage it.

## What you need

- A Linux VM (the whole project must run in a VM).
- `docker` and the `docker compose` plugin.
- `make`, `git`, and sudo rights (needed for `/etc/hosts` and the data folder).

Quick check:

```bash
docker --version
docker compose version
```

## Setup from scratch

**1. Clone**

```bash
git clone <repo> inception && cd inception
```

**2. The env file** (not in the repo, you create it)

```bash
cp srcs/.env.example srcs/.env
```

Then edit it and put your login everywhere:

```ini
LOGIN=quenalla
DOMAIN_NAME=quenalla.42.fr
MYSQL_DATABASE=wordpress
MYSQL_USER=wp_user
WP_ADMIN_USER=supervisor           # must NOT contain admin / Admin
WP_ADMIN_EMAIL=supervisor@quenalla.42.fr
WP_USER=editor
WP_USER_EMAIL=editor@quenalla.42.fr
WP_TITLE=Inception
```

`LOGIN` matters: the Makefile uses it to create `/home/LOGIN/data`, and Compose
points the volumes there.

**3. The secrets** (also git-ignored, create by hand)

```bash
mkdir -p secrets
printf 'a_root_password\n'         > secrets/db_root_password.txt
printf 'a_wp_db_password\n'        > secrets/db_password.txt
printf 'wp_admin_pass\nwp_user_pass\n' > secrets/credentials.txt
chmod 600 secrets/*.txt
```

`credentials.txt` is two lines: line 1 is the WordPress admin password, line 2
the second user's. The script reads them with `sed -n '1p'` and `sed -n '2p'`.

Compose declares these files under `secrets:` and mounts each one at
`/run/secrets/<name>` inside the containers that need it.

**4. The domain**

```bash
make hosts        # adds "127.0.0.1 quenalla.42.fr" to /etc/hosts
```

## Build and launch

```bash
make
```

`make` runs three steps:

1. `check` — fails early if `.env`, the secrets, or `LOGIN` are missing.
2. `prepare` — creates `/home/quenalla/data/{mariadb,wordpress}`. The volumes
   need these folders to exist first.
3. `up` — `docker compose -f srcs/docker-compose.yml up --build -d`.

Handy targets: `make down`, `make stop`/`start`, `make logs`, `make ps`,
`make clean`, `make fclean`, `make re`.

Note: `make fclean` deletes the database and the site. It exists to test the
first-run path, not for daily use.

## Managing containers and volumes

```bash
docker compose -f srcs/docker-compose.yml ps
docker compose -f srcs/docker-compose.yml logs -f nginx
docker compose -f srcs/docker-compose.yml up -d --force-recreate wordpress

docker exec -it wordpress bash            # shell inside a container
docker exec -it mariadb mysql -u root -p  # database console

docker network ls
docker network inspect srcs_inception     # see the three members

docker volume ls
docker volume inspect srcs_db_data
docker volume rm srcs_db_data srcs_wp_data   # containers must be down first
```

Compose prefixes objects with the project name (the folder holding the compose
file), so you get `srcs_inception`, `srcs_db_data`, `srcs_wp_data`. Container
names are set explicitly (`nginx`, `wordpress`, `mariadb`) to keep `docker exec`
short.

## Where the data lives, and why it persists

| Volume | Container path | Host path |
|--------|----------------|-----------|
| `srcs_db_data` | `/var/lib/mysql` (mariadb) | `/home/quenalla/data/mariadb` |
| `srcs_wp_data` | `/var/www/html` (wordpress **and** nginx) | `/home/quenalla/data/wordpress` |

Both are named volumes (not bind mounts): declared with the `local` driver and
`driver_opts` pinning them to `/home/quenalla/data`. They still show up in
`docker volume ls` and are managed by Docker.

`wp_data` is shared by two containers on purpose: php-fpm runs the PHP files and
nginx serves the static ones, so both need the same document root.

Persistence works because the entrypoints are idempotent. MariaDB checks whether
`/var/lib/mysql/mysql` exists before creating the system tables; WordPress checks
`wp-config.php` and `wp core is-installed` before installing. On a reboot the
containers restart (`restart: unless-stopped`), find the data already there, and
skip setup. That's why the persistence test passes.

To test it yourself: edit a page in WordPress, `sudo reboot`, then `make` again
and check the change is still there.

## If something breaks

| Symptom | Likely cause |
|---------|--------------|
| `make` fails creating volumes | `/home/quenalla/data` missing or wrong `LOGIN` → `make prepare` |
| mariadb restarts in a loop | check `docker logs mariadb`; often a half-init data dir → `make fclean` then `make` |
| WordPress shows the install wizard | `wp core install` failed, usually DB not reachable → `docker logs wordpress` |
| Endless redirect in the browser | `fastcgi_param HTTPS on;` missing in the nginx conf |
| 502 Bad Gateway | php-fpm not listening on 9000, or the wordpress container is down |
| Browser can't find the domain | `/etc/hosts` entry missing → `make hosts` |
