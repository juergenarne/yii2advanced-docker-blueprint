ARG PHP_VERSION=8.3
FROM php:${PHP_VERSION}-apache

# System dependencies für PHP Extensions
RUN apt-get update && apt-get install -y \
    git \
    libpq-dev \
    libpng-dev \
    libonig-dev \
    libfreetype6-dev \
    libjpeg62-turbo-dev \
    libzip-dev \
    unzip \
    mariadb-client \
    libicu-dev \
    zlib1g-dev \
    imagemagick \
    libmagickwand-dev \
    libmemcached-dev \
    pkg-config \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# PHP Extensions
RUN docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-configure intl \
    && docker-php-ext-install -j$(nproc) \
       gd \
       exif \
       intl \
       mbstring \
       pdo \
       pdo_mysql \
       mysqli \
       opcache \
       zip

# PECL Extensions
# (newer base images may already contain them: install only what is missing)
RUN if ! php -m | grep -qi '^imagick$'; then pecl list | grep -qi '^imagick' || pecl install imagick; docker-php-ext-enable imagick; fi \
    && if ! php -m | grep -qi '^memcached$'; then pecl list | grep -qi '^memcached' || pecl install memcached; docker-php-ext-enable memcached; fi

# Apache modules
RUN a2enmod rewrite headers

# Behind the proxy on the server: take the client IP from X-Forwarded-For (and log it: %a)
RUN a2enmod remoteip \
    && printf 'RemoteIPHeader X-Forwarded-For\nRemoteIPTrustedProxy 127.0.0.1 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16\n' \
       > /etc/apache2/conf-available/remoteip.conf \
    && sed -i '/^LogFormat/ s/%h/%a/' /etc/apache2/apache2.conf \
    && a2enconf remoteip \
    && echo 'ServerName localhost' > /etc/apache2/conf-available/servername.conf \
    && a2enconf servername \
    && echo 'SetEnvIf X-Forwarded-Proto "^https$" HTTPS=on' > /etc/apache2/conf-available/proxy-https.conf \
    && a2enconf proxy-https

RUN curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer

WORKDIR /var/www/html
