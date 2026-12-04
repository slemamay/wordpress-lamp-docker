#!/bin/bash
# Entrypoint WordPress : copie les fichiers au 1er démarrage, génère wp-config.php
# à partir des variables WORDPRESS_DB_* puis lance PHP-FPM.
set -e

# 1) Copier WordPress dans le volume s'il est vide
if [ ! -f /var/www/html/index.php ]; then
    echo "[wordpress] Volume vide : copie des fichiers WordPress..."
    cp -a /usr/src/wordpress/. /var/www/html/
fi

# 2) Générer wp-config.php à partir des variables d'environnement
if [ ! -f /var/www/html/wp-config.php ]; then
    echo "[wordpress] Génération de wp-config.php..."
    cp /var/www/html/wp-config-sample.php /var/www/html/wp-config.php
    SALTS=$(curl -fsS https://api.wordpress.org/secret-key/1.1/salt/ || true)

    sed -i "s/database_name_here/${WORDPRESS_DB_NAME}/" /var/www/html/wp-config.php
    sed -i "s/username_here/${WORDPRESS_DB_USER}/"      /var/www/html/wp-config.php
    sed -i "s/password_here/${WORDPRESS_DB_PASSWORD}/"  /var/www/html/wp-config.php
    sed -i "s/localhost/${WORDPRESS_DB_HOST}/"          /var/www/html/wp-config.php

    if [ -n "$SALTS" ]; then
        sed -i '/AUTH_KEY/,/NONCE_SALT/d' /var/www/html/wp-config.php
        printf '%s\n' "$SALTS" > /tmp/salts.txt
        sed -i '/@since 2.6.0/r /tmp/salts.txt' /var/www/html/wp-config.php
        rm /tmp/salts.txt
    fi
fi

# 3) Attendre que MariaDB accepte les connexions (max ~60 s)
echo "[wordpress] Attente de la base ${WORDPRESS_DB_HOST}..."
for i in $(seq 1 30); do
    if php -r "exit(@mysqli_connect('${WORDPRESS_DB_HOST}','${WORDPRESS_DB_USER}','${WORDPRESS_DB_PASSWORD}','${WORDPRESS_DB_NAME}') ? 0 : 1);"; then
        echo "[wordpress] Base joignable."
        break
    fi
    sleep 2
done

chown -R www-data:www-data /var/www/html
exec "$@"