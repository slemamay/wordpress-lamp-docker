# Image de la base de données : MariaDB (Membre 3)

# On part de l'image officielle MariaDB
FROM mariadb:11.4

# Petite description de l'image
LABEL description="MariaDB pour WordPress"

# On copie notre fichier de configuration dans l'image
COPY conf/wordpress.cnf /etc/mysql/conf.d/wordpress.cnf

# On copie notre script d'initialisation
# (il s'exécute seulement au premier démarrage, quand le volume est vide)
COPY init/01-wordpress-init.sh /docker-entrypoint-initdb.d/01-wordpress-init.sh

# On donne les bons droits aux fichiers
RUN chmod 644 /etc/mysql/conf.d/wordpress.cnf \
 && chmod +x /docker-entrypoint-initdb.d/01-wordpress-init.sh

# MariaDB écoute sur le port 3306
EXPOSE 3306

# Vérifie toutes les 15 secondes que MariaDB répond
HEALTHCHECK --interval=15s --timeout=5s --start-period=40s --retries=5 \
  CMD sh -c 'mariadb-admin ping -h 127.0.0.1 -uroot -p"$MYSQL_ROOT_PASSWORD" --silent' || exit 1