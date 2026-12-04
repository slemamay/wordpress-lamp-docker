# ============================================================
# Image "WordPress" : PHP 8.3-FPM + WordPress (Membre 4)
# ============================================================
FROM php:8.3-fpm

LABEL description="PHP 8.3-FPM avec WordPress pour l'architecture LAMP"

# Bibliothèques et extensions PHP requises par WordPress
RUN apt-get update && apt-get install -y --no-install-recommends \
        libfreetype6-dev libjpeg62-turbo-dev libpng-dev libwebp-dev \
        libzip-dev libicu-dev libmagickwand-dev curl ca-certificates \
    && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
    && docker-php-ext-install -j"$(nproc)" mysqli pdo_mysql gd zip intl exif opcache bcmath \
    && pecl install imagick && docker-php-ext-enable imagick \
    && rm -rf /var/lib/apt/lists/*

# Configuration PHP (upload, mémoire, opcache)
RUN { \
      echo 'upload_max_filesize=64M'; \
      echo 'post_max_size=64M'; \
      echo 'memory_limit=256M'; \
      echo 'max_execution_time=300'; \
    } > /usr/local/etc/php/conf.d/wordpress.ini \
 && { \
      echo 'opcache.enable=1'; \
      echo 'opcache.memory_consumption=128'; \
      echo 'opcache.max_accelerated_files=4000'; \
      echo 'opcache.revalidate_freq=2'; \
    } > /usr/local/etc/php/conf.d/opcache-recommended.ini

# Téléchargement de WordPress dans /usr/src (copié dans le volume au 1er démarrage)
ENV WORDPRESS_VERSION=latest
RUN curl -fsSL "https://wordpress.org/wordpress-${WORDPRESS_VERSION}.tar.gz" -o /tmp/wp.tar.gz \
 && tar -xzf /tmp/wp.tar.gz -C /usr/src \
 && rm /tmp/wp.tar.gz \
 && chown -R www-data:www-data /usr/src/wordpress

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

WORKDIR /var/www/html
EXPOSE 9000

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["php-fpm"]