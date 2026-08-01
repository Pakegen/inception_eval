#!/bin/bash
set -e

mkdir -p /run/mysqld
chown -R mysql:mysql /run/mysqld /var/lib/mysql

if [ ! -d "/var/lib/mysql/mysql" ]; then
	echo ">> Premier lancement : creation des tables systeme"
	mysql_install_db --user=mysql --datadir=/var/lib/mysql --skip-test-db > /dev/null
fi

DB_PASSWORD=$(cat /run/secrets/db_password)
DB_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)

{
	echo "CREATE DATABASE IF NOT EXISTS ${MYSQL_DATABASE};"
	echo "CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';"
	echo "ALTER USER '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';"
	echo "GRANT ALL PRIVILEGES ON ${MYSQL_DATABASE}.* TO '${MYSQL_USER}'@'%';"
	echo "ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';"
	echo "FLUSH PRIVILEGES;"
} > /etc/mysql/init.sql

chown mysql:mysql /etc/mysql/init.sql
chmod 600 /etc/mysql/init.sql

echo ">> Configuration appliquee au demarrage :"
sed "s/IDENTIFIED BY '.*'/IDENTIFIED BY '***'/" /etc/mysql/init.sql

echo ">> Demarrage de MariaDB"
exec mysqld --user=mysql --init-file=/etc/mysql/init.sql
