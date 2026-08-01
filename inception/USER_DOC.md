# USER_DOC — User guide

This is for someone who just wants to run the project and use the site. If you
want to set it up from scratch, see DEV_DOC.md instead.

## What you get

Once it's running, you have a full WordPress website served over HTTPS. Three
things run behind it:

- **NGINX** publishes the site on `https://quenalla.42.fr` (port 443, HTTPS
  only). It's the only door in.
- **WordPress** is the site itself (php-fpm runs the PHP).
- **MariaDB** stores all the data.

The site is already installed and configured — you never see the WordPress setup
wizard.

## Start and stop

Run everything from the project root.

| What | Command |
|------|---------|
| Build and start | `make` |
| Stop (keep containers) | `make stop` |
| Start again | `make start` |
| Stop and remove | `make down` |
| Wipe everything and rebuild (**deletes data**) | `make re` |

The first `make` takes a few minutes (it builds the images and installs
WordPress). After that it's a few seconds.

Your data survives `make down` and even a reboot. Only `make re` / `make fclean`
erase it.

## Access the site and the admin panel

- Website: `https://quenalla.42.fr`
- Admin panel: `https://quenalla.42.fr/wp-admin`

Two things to know:

- The certificate is self-signed, so the browser warns you the first time.
  That's expected — click "Advanced" then continue.
- Only HTTPS works. `http://quenalla.42.fr` won't connect, on purpose.

There are two accounts:

- **supervisor** — the administrator. Can do everything (edit pages, manage
  users). The name has no "admin" in it, as the subject requires.
- **editor** — a regular author. Can log in and post comments.

## Where the passwords are

Nothing sensitive is in the git repo. Credentials live in two places on the
machine:

```
srcs/.env                     non-sensitive config (domain, db name, usernames)
secrets/db_root_password.txt  MariaDB root password
secrets/db_password.txt       MariaDB password used by WordPress
secrets/credentials.txt       line 1 = WordPress admin password
                              line 2 = second user password
```

Both `srcs/.env` and `secrets/*.txt` are git-ignored. The secret files get
mounted read-only inside the containers under `/run/secrets/`.

To change a password: edit the file, then `make re` to rebuild from scratch
(passwords are applied on first setup).

## Check that it's working

```bash
docker compose -f srcs/docker-compose.yml ps    # the 3 must be "Up"

curl -kI https://quenalla.42.fr                 # expect 200 OK
curl -I http://quenalla.42.fr                   # expect connection refused

docker volume ls                                # srcs_db_data, srcs_wp_data

docker exec -it mariadb mysql -u root -p        # then: SHOW DATABASES;
```

If a container keeps restarting, `docker logs <name>` tells you why. The usual
culprits are a missing secret file or a wrong `LOGIN` in `srcs/.env`.
