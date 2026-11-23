# wordpress-lamp-docker

Déploiement Dockerisé de WordPress (architecture LAMP) avec Docker Compose.

## Structure du projet

- `webserver/` : Dockerfile du serveur web (Apache ou Nginx + PHP 8.x) - Membre 2
- `database/` : Dockerfile de la base MariaDB/MySQL - Membre 3
- `wordpress/` : Dockerfile de WordPress - Membre 4
- `docker-compose.yml` : orchestration des 3 services - Membre 1

## Préparation (à faire une seule fois sur chaque ordinateur)

Le réseau et le volume sont déclarés `external` : chaque membre doit les créer sur sa machine.

    docker network create wordpress_network
    docker volume create wordpress_db_data

## Lancer le projet

    docker compose up -d --build

Le site est ensuite accessible sur http://localhost:8080

## Arrêter le projet

    docker compose down

## Identifiants de la base de données

- Base : wordpress
- Utilisateur : wpuser
- Mot de passe : wppass
- Mot de passe root : rootpass