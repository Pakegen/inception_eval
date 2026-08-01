#!/bin/bash
set -e

mkdir -p /run/php

DB_PASSWORD=$(cat /run/secrets/db_password)
WP_ADMIN_PASSWORD=$(sed -n '1p' /run/secrets/credentials)
WP_USER_PASSWORD=$(sed -n '2p' /run/secrets/credentials)

echo ">> Attente de MariaDB"
READY=0
for i in $(seq 1 60); do
	if mysqladmin ping -h mariadb -u "${MYSQL_USER}" -p"${DB_PASSWORD}" --silent 2>/dev/null; then
		READY=1
		break
	fi
	sleep 2
done

if [ "$READY" -ne 1 ]; then
	echo ">> ERREUR : MariaDB injoignable avec l'utilisateur ${MYSQL_USER}"
	exit 1
fi
echo ">> MariaDB est prete"

cd /var/www/html

if [ ! -f wp-settings.php ]; then
	echo ">> Telechargement de WordPress"
	wp core download --allow-root
fi

if [ ! -f wp-config.php ]; then
	echo ">> Generation de wp-config.php"
	wp config create \
		--dbname="${MYSQL_DATABASE}" \
		--dbuser="${MYSQL_USER}" \
		--dbpass="${DB_PASSWORD}" \
		--dbhost=mariadb \
		--allow-root
fi

if ! wp core is-installed --allow-root 2>/dev/null; then
	echo ">> Installation de WordPress"
	wp core install \
		--url="https://${DOMAIN_NAME}" \
		--title="${WP_TITLE}" \
		--admin_user="${WP_ADMIN_USER}" \
		--admin_password="${WP_ADMIN_PASSWORD}" \
		--admin_email="${WP_ADMIN_EMAIL}" \
		--skip-email \
		--allow-root

	wp user create "${WP_USER}" "${WP_USER_EMAIL}" \
		--user_pass="${WP_USER_PASSWORD}" \
		--role=author \
		--allow-root

	echo ">> WordPress installe"
fi

chown -R www-data:www-data /var/www/html

echo ">> Demarrage de php-fpm"
exec php-fpm8.2 -F
