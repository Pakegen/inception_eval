#!/bin/bash
set -e

if [ ! -f "/etc/nginx/ssl/inception.crt" ]; then
    echo ">> Generation du certificat TLS auto-signe pour ${DOMAIN_NAME}"
    mkdir -p /etc/nginx/ssl
    openssl req -x509 -nodes -days 365 \
        -newkey rsa:2048 \
        -keyout /etc/nginx/ssl/inception.key \
        -out   /etc/nginx/ssl/inception.crt \
        -subj "/C=FR/ST=IDF/L=Paris/O=42/OU=inception/CN=${DOMAIN_NAME}"
fi

envsubst '${DOMAIN_NAME}' \
    < /etc/nginx/templates/wordpress.conf.template \
    > /etc/nginx/sites-enabled/wordpress.conf

nginx -t

echo ">> Demarrage de NGINX"
exec nginx -g "daemon off;"
