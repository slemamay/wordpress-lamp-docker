# Déploiement Dockerisé d'une plateforme WordPress (architecture LAMP)

**Mini-projet · Langages évolués · ISG Tunis · Enseignant : Dr. BAATI · Décembre 2026**

**Équipe :** [Membre 1 : NOM Prénom] · [Membre 2 : NOM Prénom] · [Membre 3 : NOM Prénom] · [Membre 4 : NOM Prénom]

**Dépôt GitHub :** https://github.com/slemamay/wordpress-lamp-docker

---

## Table des matières

1. [Introduction](#1-introduction)
2. [Architecture](#2-architecture)
3. [Prérequis et installation](#3-prérequis-et-installation)
4. [Gestion du réseau Docker](#4-gestion-du-réseau-docker)
5. [Gestion des volumes Docker](#5-gestion-des-volumes-docker)
6. [Serveur web (Nginx)](#6-serveur-web-nginx)
7. [Base de données (MariaDB)](#7-base-de-données-mariadb)
8. [WordPress (PHP-FPM)](#8-wordpress-php-fpm)
9. [Docker Compose](#9-docker-compose)
10. [Tests et validation](#10-tests-et-validation)
11. [Problèmes rencontrés et solutions](#11-problèmes-rencontrés-et-solutions)
12. [Limites et améliorations possibles](#12-limites-et-améliorations-possibles)
13. [Conclusion](#13-conclusion)

---

## 1. Introduction

### 1.1 Objectif du projet

L'objectif de ce mini-projet est de déployer de manière automatisée une plateforme WordPress en utilisant Docker et Docker Compose. La plateforme repose sur l'architecture LAMP (Linux, Apache2 ou Nginx, MySQL ou MariaDB, PHP 8.x) et met en œuvre une gestion dédiée du réseau et des volumes afin d'obtenir un déploiement robuste et reproductible.

La contrainte principale du sujet est que **tous les conteneurs doivent être construits à partir de nos propres images Docker**, c'est-à-dire à partir de Dockerfile écrits par l'équipe, et non en utilisant directement des images toutes faites dans le fichier `docker-compose.yml`.

### 1.2 Technologies utilisées

- **Docker** et **Docker Compose** : conteneurisation et orchestration
- **Nginx 1.27 (Alpine)** : serveur web
- **PHP 8.3-FPM** : exécution du code PHP de WordPress
- **MariaDB 11.4** : base de données
- **WordPress (dernière version stable)** : application web
- **Git / GitHub** : travail collaboratif

### 1.3 Répartition du travail

| Membre | Partie | Travail réalisé |
|---|---|---|
| 1 | Infrastructure Docker | Installation de Docker, création du réseau dédié et du volume de la base, arborescence du dépôt et `docker-compose.yml` |
| 2 | Serveur web | Dockerfile Nginx et sa configuration |
| 3 | Base de données | Dockerfile MariaDB, configuration, script d'initialisation (utilisateur, mot de passe, base dédiée) |
| 4 | WordPress, tests et documentation | Dockerfile WordPress, test dans le navigateur, test de persistance, rédaction de la documentation |

---

## 2. Architecture

### 2.1 Vue d'ensemble

```
Navigateur --> http://localhost:8080
                    |
                    v
[ webserver ]  Nginx (port 80)            Dockerfile : webserver/
                    |  FastCGI (port 9000)
                    v
[ wordpress ]  PHP 8.3-FPM + WordPress    Dockerfile : wordpress/
                    |  MySQL (port 3306)
                    v
[ db ]         MariaDB                    Dockerfile : database/
```

### 2.2 Rôle de chaque conteneur

- **wp_web (Nginx)** : seul conteneur exposé à l'extérieur (port 8080 de l'hôte vers le port 80 du conteneur). Il sert directement les fichiers statiques et transmet les requêtes PHP au conteneur WordPress via le protocole FastCGI.
- **wp_app (PHP-FPM + WordPress)** : exécute le code PHP de WordPress. Il n'est pas exposé à l'extérieur : il n'est joignable que par Nginx, sur le réseau Docker.
- **wp_db (MariaDB)** : stocke les articles, utilisateurs et réglages de WordPress. Il n'est lui non plus pas publié sur l'hôte.

### 2.3 Choix techniques

Nous avons choisi la combinaison **Nginx + PHP-FPM** plutôt qu'Apache avec mod_php, car elle sépare clairement le serveur web de l'interpréteur PHP : chaque composant devient un conteneur indépendant avec une seule responsabilité, ce qui correspond à la philosophie Docker (un processus principal par conteneur). Le « L » de LAMP est assuré par les systèmes Linux des images de base (Alpine pour Nginx, Debian pour PHP et MariaDB).

Nous avons choisi **MariaDB** pour sa compatibilité totale avec MySQL, sa licence libre et son image officielle bien maintenue.

### 2.4 Structure du dépôt

```
wordpress-lamp-docker/
├── docker-compose.yml
├── README.md
├── .gitattributes
├── database/
│   ├── Dockerfile
│   ├── conf/wordpress.cnf
│   └── init/01-wordpress-init.sh
├── webserver/
│   ├── Dockerfile
│   └── nginx/default.conf
├── wordpress/
│   ├── Dockerfile
│   ├── docker-entrypoint.sh
│   └── .dockerignore
└── docs/
    ├── DOCUMENTATION.md
    └── screenshots/
```

![Structure initiale du projet](screenshots/03-structure.png)

![Contenu du dossier wordpress](screenshots/17-wp-structure.png)

---

## 3. Prérequis et installation

### 3.1 Prérequis

- Un ordinateur sous Windows, macOS ou Linux avec la virtualisation activée
- **Docker Desktop** (Windows/macOS) ou Docker Engine (Linux), qui inclut Docker Compose v2
- **Git**
- Une connexion Internet (téléchargement des images de base, de WordPress et des clés de sécurité)
- Le port **8080** libre sur la machine hôte

### 3.2 Vérification de l'installation

```bash
docker --version
docker compose version
```

![Versions de Docker et Docker Compose](screenshots/16-versions.png)

### 3.3 Récupération et lancement du projet

```bash
git clone https://github.com/slemamay/wordpress-lamp-docker.git
cd wordpress-lamp-docker

docker network create wordpress_network
docker volume create wordpress_db_data

docker compose up -d --build
```

Le site est ensuite accessible à l'adresse **http://localhost:8080**. Le premier démarrage prend environ une minute (construction des images, initialisation de la base, copie de WordPress).

### 3.4 Arrêt du projet

```bash
docker compose down
```

Cette commande supprime les conteneurs mais **conserve les volumes** (donc les données). Pour supprimer aussi les volumes créés par Compose, il faudrait ajouter l'option `-v` : à n'utiliser que volontairement.

---

## 4. Gestion du réseau Docker

### 4.1 Pourquoi un réseau dédié ?

Le sujet impose un réseau dédié à l'application. Nous avons créé un réseau de type **bridge** nommé `wordpress_network`. Ses avantages :

- **Isolation** : les trois conteneurs communiquent entre eux sans être mélangés avec les autres conteneurs de la machine.
- **Résolution DNS automatique** : sur un réseau défini par l'utilisateur, Docker fournit un DNS interne. Les conteneurs se joignent par le **nom du service** : Nginx contacte `wordpress:9000` et WordPress contacte la base avec `WORDPRESS_DB_HOST=db`. Aucune adresse IP n'est écrite en dur.
- **Sécurité** : seul le port 8080 de Nginx est publié sur l'hôte. Les ports 9000 (PHP-FPM) et 3306 (MariaDB) ne sont accessibles qu'à l'intérieur du réseau.

### 4.2 Création et déclaration

Création manuelle (une seule fois par machine) :

```bash
docker network create wordpress_network
```

Déclaration dans `docker-compose.yml` :

```yaml
networks:
  wordpress_network:
    external: true
```

Le mot-clé `external: true` indique à Compose que le réseau existe déjà et qu'il ne doit ni le créer ni le supprimer. C'est pourquoi la commande de création doit être exécutée **avant** le premier `docker compose up` sur chaque machine.

### 4.3 Vérification

```bash
docker network ls
docker network inspect wordpress_network
```

La section `Containers` de la commande `inspect` doit lister `wp_db`, `wp_app` et `wp_web`.

![Création du réseau](screenshots/01-reseau.png)

![Réseau et volume sur ma machine](screenshots/18-network-volume-local.png)

![Inspection du réseau : les trois conteneurs](screenshots/30-network-inspect.png)

---

## 5. Gestion des volumes Docker

Les conteneurs sont éphémères : si on supprime un conteneur, son système de fichiers disparaît. Les volumes Docker permettent de conserver les données en dehors du cycle de vie des conteneurs. Le projet utilise deux volumes.

### 5.1 Volume `wordpress_db_data` : données de la base

- **Rôle** : stocker les fichiers de MariaDB (`/var/lib/mysql`), donc tout le contenu du site (articles, comptes, réglages).
- **Type** : volume nommé, créé manuellement et déclaré `external: true`. Son nom reste donc exactement `wordpress_db_data`, et il n'est pas supprimé par `docker compose down -v`.
- **Création** : `docker volume create wordpress_db_data`
- **Montage** : `wordpress_db_data:/var/lib/mysql` dans le service `db`.

### 5.2 Volume `wordpress_files` : fichiers de WordPress

- **Rôle** : contenir les fichiers de WordPress (`/var/www/html`) : code, thèmes, extensions et images téléversées.
- **Particularité** : il est **partagé entre deux conteneurs**. Le conteneur `wordpress` l'utilise en lecture et écriture (PHP doit pouvoir écrire les médias et les mises à jour), tandis que `webserver` le monte en **lecture seule** (`:ro`) pour servir les fichiers statiques (images, CSS, JavaScript) sans passer par PHP.
- **Type** : volume géré par Compose. Docker lui ajoute le préfixe du projet : il apparaît sous le nom `wordpress-lamp-docker_wordpress_files`.
- **Remplissage** : au premier démarrage, le script d'entrée du conteneur WordPress copie les fichiers depuis `/usr/src/wordpress` vers le volume vide.

### 5.3 Vérification

```bash
docker volume ls
docker volume inspect wordpress_db_data
```

![Création du volume](screenshots/02-volume.png)

![Inspection du volume de la base](screenshots/15-db-volume.png)

![Les volumes sont toujours présents après docker compose down](screenshots/28-volumes-still-there.png)

---

## 6. Serveur web (Nginx)

### 6.1 Dockerfile (`webserver/Dockerfile`)

- `FROM nginx:1.27-alpine` : image de base légère (Alpine Linux), version fixée pour garantir la reproductibilité.
- `LABEL` : description de l'image.
- `RUN rm -f /etc/nginx/conf.d/default.conf` : supprime la configuration par défaut de Nginx.
- `COPY nginx/default.conf /etc/nginx/conf.d/default.conf` : installe notre configuration.
- `EXPOSE 80` : documente le port d'écoute.
- `HEALTHCHECK` : toutes les 30 secondes, une requête `wget` sur `/nginx-health` vérifie que Nginx répond (3 échecs consécutifs rendent le conteneur `unhealthy`).
- `CMD ["nginx", "-g", "daemon off;"]` : lance Nginx au premier plan, condition nécessaire pour qu'un conteneur reste actif.

![Structure du dossier webserver](screenshots/04-webserver-structure.png)

![Dockerfile Nginx](screenshots/05-webserver-dockerfile.png)

![Construction de l'image Nginx](screenshots/07-build-webserver.png)

![Images Docker construites](screenshots/08-images.png)

### 6.2 Configuration (`webserver/nginx/default.conf`)

La configuration définit un seul serveur virtuel écoutant sur le port 80. Ses principaux éléments :

- **Racine et index** : `root /var/www/html;` (le volume partagé avec WordPress) et `index index.php index.html;`.
- **`client_max_body_size 64M`** : autorise l'envoi de fichiers jusqu'à 64 Mo (cohérent avec `upload_max_filesize` de PHP).
- **`server_tokens off`** : masque la version de Nginx dans les réponses HTTP.
- **En-têtes de sécurité** : `X-Content-Type-Options: nosniff` et `X-Frame-Options: SAMEORIGIN`.
- **Compression gzip** pour les fichiers CSS, JavaScript, JSON, SVG et XML.
- **Route de santé** `/nginx-health` : répond `ok` ; utilisée par le HEALTHCHECK, sans journalisation.
- **Permaliens WordPress** : `try_files $uri $uri/ /index.php?$args;` renvoie vers `index.php` toute URL qui ne correspond pas à un fichier existant, ce qui permet les adresses propres de WordPress.
- **Traitement de PHP** : toute requête vers un fichier `.php` est transmise par FastCGI au conteneur PHP-FPM avec `fastcgi_pass wordpress:9000;`. Le paramètre `SCRIPT_FILENAME` indique à PHP-FPM le chemin du script, qui est le même dans les deux conteneurs grâce au volume partagé. Le délai de lecture est porté à 300 secondes pour les opérations longues.
- **Cache navigateur** : les fichiers statiques (images, CSS, JS, polices) reçoivent une expiration de 30 jours.
- **Fichiers cachés** : l'accès aux fichiers commençant par un point est interdit (sauf `.well-known`).

![Configuration Nginx](screenshots/06-nginx-conf.png)

---

## 7. Base de données (MariaDB)

### 7.1 Dockerfile (`database/Dockerfile`)

- `FROM mariadb:11.4` : image officielle MariaDB, version fixée.
- `COPY conf/wordpress.cnf /etc/mysql/conf.d/wordpress.cnf` : ajoute notre fichier de configuration.
- `COPY init/01-wordpress-init.sh /docker-entrypoint-initdb.d/` : ajoute le script d'initialisation. Tout script placé dans ce dossier est exécuté automatiquement, **uniquement au premier démarrage**, lorsque le volume de données est vide.
- `RUN chmod` : donne les droits d'exécution au script et les bons droits au fichier de configuration.
- `EXPOSE 3306` : port de MariaDB.
- `HEALTHCHECK` : toutes les 15 secondes, `mariadb-admin ping` vérifie que le serveur répond (période de grâce de 40 secondes au démarrage, 5 essais).

![Structure du dossier database](screenshots/09-db-structure.png)

![Dockerfile MariaDB](screenshots/10-db-dockerfile.png)

![Construction de l'image MariaDB](screenshots/11-db-build.png)

![Conteneur MariaDB en état healthy](screenshots/12-db-healthy.png)

### 7.2 Configuration (`database/conf/wordpress.cnf`)

- `character-set-server = utf8mb4` et `collation-server = utf8mb4_unicode_ci` : encodage complet gérant les accents et les émojis.
- `bind-address = 0.0.0.0` : accepte les connexions des autres conteneurs du réseau.
- `skip-name-resolve` : désactive la résolution DNS des clients, ce qui accélère les connexions.
- `max_allowed_packet = 64M` : permet les requêtes volumineuses (imports).
- `innodb_buffer_pool_size = 256M` : mémoire allouée au cache InnoDB.
- Section `[client]` : encodage `utf8mb4` par défaut pour les outils clients.

![Vérification de l'encodage](screenshots/14-db-encodage.png)

### 7.3 Utilisateur, mot de passe et base dédiée

La base, l'utilisateur et les mots de passe sont créés automatiquement par l'image MariaDB à partir des variables d'environnement définies dans `docker-compose.yml` :

| Variable | Valeur | Rôle |
|---|---|---|
| `MYSQL_DATABASE` | `wordpress` | Base dédiée à WordPress |
| `MYSQL_USER` | `wpuser` | Utilisateur de WordPress |
| `MYSQL_PASSWORD` | `wppass` | Mot de passe de l'utilisateur |
| `MYSQL_ROOT_PASSWORD` | `rootpass` | Mot de passe de l'administrateur |

Le script `01-wordpress-init.sh` complète cette configuration : il applique le jeu de caractères `utf8mb4` à la base WordPress, accorde à `wpuser` tous les droits sur cette base uniquement (`GRANT ALL PRIVILEGES ... wordpress.*`), puis recharge les privilèges. WordPress se connecte donc avec un utilisateur limité à sa propre base, et non avec le compte root.

![Test de connexion avec l'utilisateur wpuser](screenshots/13-db-test-user.png)

---

## 8. WordPress (PHP-FPM)

### 8.1 Dockerfile (`wordpress/Dockerfile`)

Le Dockerfile part de `php:8.3-fpm` et se compose de cinq étapes :

1. **Dépendances système et extensions PHP.** Installation des bibliothèques nécessaires (images, compression, internationalisation), puis des extensions PHP requises ou recommandées par WordPress : `mysqli` et `pdo_mysql` (connexion à MariaDB), `gd` et `imagick` (traitement des images), `zip`, `intl`, `exif`, `bcmath` et `opcache` (performances). Le cache d'apt est supprimé dans la même instruction `RUN` pour limiter la taille de l'image.
2. **Configuration PHP.** Deux fichiers sont générés dans `conf.d` : `wordpress.ini` (`upload_max_filesize=64M`, `post_max_size=64M`, `memory_limit=256M`, `max_execution_time=300`) et `opcache-recommended.ini` (paramètres OPcache).
3. **Téléchargement de WordPress.** L'archive de la dernière version est téléchargée depuis wordpress.org et extraite dans `/usr/src/wordpress`, dossier tampon dans l'image, appartenant à l'utilisateur `www-data`.
4. **Script d'entrée.** Copie de `docker-entrypoint.sh` dans `/usr/local/bin` et ajout du droit d'exécution.
5. **Lancement.** `EXPOSE 9000` (port de PHP-FPM), `ENTRYPOINT` vers notre script et `CMD ["php-fpm"]` pour démarrer PHP-FPM au premier plan.

Le fichier `.dockerignore` exclut `.git` et les fichiers Markdown du contexte de construction.

![Construction de l'image WordPress](screenshots/19-build-wordpress.png)

![Les trois images construites à partir de nos Dockerfile](screenshots/20-images-all.png)

### 8.2 Script d'entrée (`wordpress/docker-entrypoint.sh`)

Ce script s'exécute à chaque démarrage du conteneur, avant PHP-FPM. Il accomplit trois tâches, puis passe la main à PHP-FPM avec `exec "$@"`.

1. **Remplissage du volume.** Si `/var/www/html/index.php` n'existe pas (volume vide), les fichiers de WordPress sont copiés depuis `/usr/src/wordpress`. Lors des redémarrages suivants, le volume est déjà rempli et rien n'est écrasé : les données et le contenu téléversé sont préservés.
2. **Génération de `wp-config.php`.** Si le fichier n'existe pas, il est créé à partir de `wp-config-sample.php`. Les valeurs `database_name_here`, `username_here`, `password_here` et `localhost` sont remplacées par les variables d'environnement `WORDPRESS_DB_NAME`, `WORDPRESS_DB_USER`, `WORDPRESS_DB_PASSWORD` et `WORDPRESS_DB_HOST`. Des clés de sécurité uniques (salts) sont récupérées auprès de l'API officielle de WordPress.
3. **Attente de la base de données.** Jusqu'à 30 tentatives espacées de 2 secondes (environ 60 secondes) sont effectuées avec `mysqli_connect`, afin que PHP ne démarre pas avant que MariaDB soit prête.

Enfin, `chown -R www-data:www-data` donne la propriété des fichiers à l'utilisateur sous lequel PHP-FPM s'exécute, ce qui permet à WordPress d'écrire dans `wp-content` (téléversements, thèmes, extensions).

### 8.3 Connexion à la base de données

WordPress est configuré par les variables d'environnement du service `wordpress` dans `docker-compose.yml` :

- `WORDPRESS_DB_HOST: db` : le nom du service MariaDB, résolu par le DNS du réseau Docker
- `WORDPRESS_DB_NAME: wordpress`
- `WORDPRESS_DB_USER: wpuser`
- `WORDPRESS_DB_PASSWORD: wppass`

Ces valeurs correspondent à celles du service `db`. On peut vérifier qu'elles ont bien été injectées dans `wp-config.php` :

```bash
docker compose exec wordpress grep -E "DB_(NAME|USER|HOST)" /var/www/html/wp-config.php
```

![Journaux du conteneur WordPress](screenshots/22-logs-wordpress.png)

![Variables de connexion dans wp-config.php](screenshots/23-wp-config.png)

---

## 9. Docker Compose

### 9.1 Le fichier `docker-compose.yml`

```yaml
services:
  db:
    build: ./database
    container_name: wp_db
    restart: unless-stopped
    environment:
      MYSQL_ROOT_PASSWORD: rootpass
      MYSQL_DATABASE: wordpress
      MYSQL_USER: wpuser
      MYSQL_PASSWORD: wppass
    volumes:
      - wordpress_db_data:/var/lib/mysql
    networks:
      - wordpress_network

  wordpress:
    build: ./wordpress
    container_name: wp_app
    restart: unless-stopped
    depends_on:
      db:
        condition: service_healthy
    environment:
      WORDPRESS_DB_HOST: db
      WORDPRESS_DB_NAME: wordpress
      WORDPRESS_DB_USER: wpuser
      WORDPRESS_DB_PASSWORD: wppass
    volumes:
      - wordpress_files:/var/www/html
    networks:
      - wordpress_network

  webserver:
    build: ./webserver
    container_name: wp_web
    restart: unless-stopped
    depends_on:
      - wordpress
    ports:
      - "8080:80"
    volumes:
      - wordpress_files:/var/www/html:ro
    networks:
      - wordpress_network

networks:
  wordpress_network:
    external: true

volumes:
  wordpress_db_data:
    external: true
  wordpress_files:
```

### 9.2 Explication des directives

- **`build`** : chaque service est construit à partir de notre propre Dockerfile (dossiers `database`, `wordpress` et `webserver`), conformément à la consigne du sujet. Aucun service n'utilise directement une image prête à l'emploi.
- **`container_name`** : noms fixes et lisibles (`wp_db`, `wp_app`, `wp_web`).
- **`restart: unless-stopped`** : les conteneurs redémarrent automatiquement après une panne ou un redémarrage de la machine, sauf arrêt volontaire.
- **`environment`** : transmet la configuration (identifiants de la base) aux conteneurs.
- **`depends_on`** : définit l'ordre de démarrage. WordPress attend que la base soit **saine** (`service_healthy`, grâce au HEALTHCHECK de MariaDB) ; Nginx démarre après WordPress.
- **`ports: "8080:80"`** : seul Nginx est publié sur l'hôte.
- **`volumes`** : montage des deux volumes décrits à la section 5 ; Nginx monte `wordpress_files` en lecture seule.
- **`networks`** : les trois services rejoignent le réseau dédié `wordpress_network`.

### 9.3 Commandes utiles

```bash
docker compose up -d --build   # construire et démarrer
docker compose ps              # état des conteneurs
docker compose logs wordpress  # journaux d'un service
docker compose down            # arrêter et supprimer les conteneurs (volumes conservés)
docker compose restart db      # redémarrer un seul service
```

![État des trois conteneurs](screenshots/21-compose-ps.png)

---

## 10. Tests et validation

### 10.1 Test 1 : construction et démarrage

- **Commande** : `docker compose up -d --build` puis `docker compose ps`
- **Résultat attendu** : trois images construites à partir de nos Dockerfile ; trois conteneurs actifs (`wp_db` en état `healthy`, `wp_app` et `wp_web` actifs).

![Résultat de docker compose ps](screenshots/21-compose-ps.png)

### 10.2 Test 2 : accès à WordPress depuis le navigateur

- **Procédure** : ouvrir http://localhost:8080.
- **Résultat attendu** : la page d'installation de WordPress s'affiche, ce qui prouve que toute la chaîne fonctionne : Nginx reçoit la requête, la transmet à PHP-FPM, et WordPress se connecte à MariaDB.
- **Installation** : choix de la langue, titre du site, compte administrateur, puis connexion au tableau de bord (`/wp-admin`).

![Page d'installation de WordPress](screenshots/24-wp-installer.png)

![Tableau de bord WordPress](screenshots/25-wp-dashboard.png)

### 10.3 Test 3 : création de contenu

- **Procédure** : créer un article intitulé « Test de persistance » avec du texte et une image téléversée, puis le publier.
- **Résultat attendu** : l'article et l'image s'affichent sur le site. Cela valide l'écriture en base de données, le téléversement de fichiers (droits `www-data`) et le service des images par Nginx via le volume partagé.

![Article publié avant le redémarrage](screenshots/26-wp-post-before.png)

### 10.4 Test 4 : persistance des données après redémarrage

C'est le test central du sujet.

- **Procédure** :
  1. `docker compose down` : suppression des conteneurs
  2. `docker compose ps` : la liste est vide
  3. `docker volume ls` : les volumes existent toujours
  4. `docker compose up -d` : recréation des conteneurs
  5. Recharger http://localhost:8080
- **Résultat attendu** : l'installation n'est pas à refaire ; l'article, l'image et le compte administrateur sont toujours présents.
- **Explication** : les conteneurs ont été détruits, mais les données sont dans les volumes `wordpress_db_data` (base) et `wordpress_files` (fichiers). Au redémarrage, MariaDB retrouve ses données et le script d'entrée détecte que WordPress est déjà installé dans le volume.

![Arrêt et suppression des conteneurs](screenshots/27-compose-down.png)

![Volumes toujours présents](screenshots/28-volumes-still-there.png)

![Article toujours présent après le redémarrage](screenshots/29-wp-post-after.png)

### 10.5 Test 5 : vérifications complémentaires

- **Réseau** : `docker network inspect wordpress_network` liste les trois conteneurs.
- **Base de données** : `docker compose exec db mariadb -uwpuser -pwppass wordpress -e "SHOW TABLES;"` affiche les tables WordPress (`wp_posts`, `wp_users`, etc.), preuve que les données sont bien dans la base dédiée.
- **Redémarrage de la seule base** : `docker compose restart db` puis rechargement du site ; WordPress doit continuer à fonctionner.

![Tables WordPress dans la base](screenshots/31-db-tables.png)

---

## 11. Problèmes rencontrés et solutions

### 11.1 Fins de ligne Windows (CRLF) dans les scripts

- **Problème** : sous Windows, Git peut convertir les fins de ligne en CRLF. Un script `.sh` en CRLF échoue dans un conteneur Linux (erreur du type `/bin/bash^M : not found`), ce qui peut faire échouer l'initialisation de la base ou l'entrypoint de WordPress.
- **Solution** : ajout d'un fichier `.gitattributes` imposant les fins de ligne LF pour les scripts, fichiers de configuration, Dockerfile et fichiers YAML.

### 11.2 Démarrage de WordPress avant que la base soit prête

- **Problème** : MariaDB met plusieurs secondes à initialiser ses données. Un `depends_on` simple attend seulement le **démarrage** du conteneur, pas la disponibilité réelle de la base ; WordPress pouvait alors afficher « Error establishing a database connection ».
- **Solution** : double protection. D'une part le HEALTHCHECK de MariaDB associé à `depends_on: condition: service_healthy`, d'autre part une boucle d'attente dans le script d'entrée de WordPress.

### 11.3 Réseau et volume `external`

- **Problème** : le réseau et le volume de la base étant déclarés `external: true`, `docker compose up` échoue s'ils n'ont pas été créés au préalable sur la machine.
- **Solution** : documenter les deux commandes de préparation (`docker network create` et `docker volume create`) dans le README et la section 3.3, à exécuter une seule fois par machine.

### 11.4 Port 8080 déjà utilisé

- **Problème** : au lancement, l'erreur `ports are not available: ... bind: Only one usage of each socket address` est apparue, car un autre programme de la machine utilisait déjà le port 8080. Les images étaient construites et la base était saine, mais Nginx ne pouvait pas démarrer.
- **Solution** : identifier le programme (`netstat -ano | findstr :8080`) et l'arrêter, ou changer le port publié dans `docker-compose.yml` (par exemple `"8081:80"`), le site étant alors accessible sur http://localhost:8081.

### 11.5 Remplissage unique du volume `wordpress_files`

- **Problème** : les fichiers de WordPress ne sont copiés dans le volume qu'au premier démarrage. Si l'image est reconstruite plus tard, le volume conserve les anciens fichiers.
- **Solution** : comportement voulu, car il protège les données de l'utilisateur. Pour repartir de zéro lors du développement, supprimer ce volume (`docker volume rm wordpress-lamp-docker_wordpress_files`) après `docker compose down`.

---

## 12. Limites et améliorations possibles

### 12.1 Limites

- **Mots de passe en clair** dans `docker-compose.yml` et dans le README : acceptable pour un projet pédagogique, mais à proscrire en production.
- **Pas de HTTPS** : le trafic entre le navigateur et Nginx n'est pas chiffré.
- **Génération de `wp-config.php` par `sed`** : un mot de passe contenant certains caractères spéciaux (comme `/`) pourrait casser la substitution.
- **Accès Internet nécessaire** au premier démarrage pour récupérer les clés de sécurité de WordPress.
- **Pas de sauvegarde automatique** des volumes.
- **Dernière version de WordPress** (`latest`) : la version obtenue dépend de la date de construction de l'image.

### 12.2 Améliorations possibles

- Stocker les secrets dans un fichier `.env` non versionné, ou utiliser les **Docker secrets**.
- Ajouter **HTTPS** avec un certificat (Let's Encrypt, ou conteneur Traefik / Nginx Proxy Manager).
- Fixer une version précise de WordPress pour des constructions reproductibles.
- Ajouter un **HEALTHCHECK** au conteneur WordPress.
- Automatiser les **sauvegardes** (`mariadb-dump` planifié, archive du volume de fichiers).
- Ajouter un cache objet (Redis) pour améliorer les performances.
- Mettre en place une intégration continue (GitHub Actions) qui construit les images et teste le déploiement.

---

## 13. Conclusion

Ce mini-projet nous a permis de déployer une plateforme WordPress complète sur une architecture LAMP entièrement conteneurisée. Trois services indépendants (Nginx, PHP-FPM avec WordPress, MariaDB), tous construits à partir de nos propres Dockerfile, communiquent par un réseau Docker dédié, et les données sont conservées dans des volumes. Les tests de redémarrage ont montré que les contenus du site survivent à la suppression des conteneurs, ce qui valide la gestion des volumes.

Au-delà de l'aspect technique, le projet nous a fait pratiquer la répartition du travail en équipe avec Git et GitHub, et nous a confrontés à des problèmes concrets (fins de ligne, ordre de démarrage, conflits de ports) dont la résolution nous a aidés à mieux comprendre le fonctionnement de Docker. L'ensemble du déploiement se lance avec une seule commande, `docker compose up -d --build`, et peut être reproduit sur n'importe quelle machine équipée de Docker.
