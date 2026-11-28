#!/bin/bash
# Script exécuté une seule fois, à la création de la base.
# La base et l'utilisateur sont déjà créés grâce aux variables du docker-compose.yml.

# Arrêter le script s'il y a une erreur
set -e

# Se connecter en root et lancer les commandes SQL
mariadb -uroot -p"${MYSQL_ROOT_PASSWORD}" <<SQL
-- Mettre l'encodage utf8mb4 sur la base WordPress
ALTER DATABASE \`${MYSQL_DATABASE}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
-- Donner tous les droits à l'utilisateur sur cette base
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
-- Appliquer les changements
FLUSH PRIVILEGES;
SQL

# Message de confirmation dans les logs
echo "Base '${MYSQL_DATABASE}' prête pour l'utilisateur '${MYSQL_USER}'."
