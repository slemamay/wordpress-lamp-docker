# wordpress-lamp-docker

Mini-projet ISG Tunis (Dr. BAATI) : déploiement Dockerisé d'une plateforme WordPress
avec architecture LAMP, orchestrée par Docker Compose.
Tous les conteneurs sont construits à partir de nos propres Dockerfile.

## Architecture

    Navigateur --> http://localhost:8080
                        |
                        v
    [ webserver ]  Nginx (port 80)            Dockerfile : webserver/
                        |  FastCGI (port 9000)
                        v
    [ wordpress ]  PHP 8.x-FPM + WordPress    Dockerfile : wordpress/
                        |  MySQL (port 3306)
                        v
    [ db ]         MariaDB                    Dockerfile : database/

- Réseau Docker dédié : `wordpress_network` (les 3 conteneurs y sont connectés)
- Volume `wordpress_db_data` : données persistantes de la base (`/var/lib/mysql`)
- Volume `wordpress_files` : fichiers WordPress partagés entre `wordpress` et `webserver` (`/var/www/html`)

## Répartition du travail

### Membre 1 : Infrastructure Docker (FAIT)
- Installation de Docker et Docker Compose
- Création du réseau `wordpress_network` et du volume `wordpress_db_data`
- Création du dépôt, de la structure des dossiers et du `docker-compose.yml`
- Captures d'écran dans `docs/screenshots/`

### Membre 2 : Serveur web (dossier `webserver/`)
- Écrire `webserver/Dockerfile` (Nginx)
- Écrire la configuration Nginx : racine `/var/www/html`, et `fastcgi_pass wordpress:9000` pour les fichiers PHP

### Membre 3 : Base de données (dossier `database/`)
- Écrire `database/Dockerfile` (MariaDB ou MySQL)
- Utiliser les variables d'environnement du `docker-compose.yml` (base, utilisateur, mots de passe)

### Membre 4 : WordPress, tests et documentation (dossier `wordpress/`)
- Écrire `wordpress/Dockerfile` (PHP 8.x-FPM, port 9000, téléchargement de WordPress)
- Configurer `wp-config.php` pour lire les variables `WORDPRESS_DB_*` du `docker-compose.yml`
- Tester le site dans le navigateur et la persistance après redémarrage des conteneurs
- Rédiger la documentation finale

## Préparation (à faire une seule fois sur chaque ordinateur)

Le réseau et le volume de la base sont déclarés `external` : chaque membre doit les créer sur sa machine.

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

## Règles de travail en équipe

- Chaque membre travaille uniquement dans son dossier, pour éviter les conflits Git.
- Toujours faire `git pull` avant de commencer, puis `git add .`, `git commit -m "message"` et `git push`.