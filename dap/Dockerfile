# syntax=docker/dockerfile:1

# Shared Dockerfile for the DAP images. What differs between PHP versions
# (the PHP version itself, extension versions) is set in docker-bake.hcl. Run
# from the root of the repository:
#
#   docker buildx bake -f dap/docker-bake.hcl 86

ARG PHP_VERSION=8.5
ARG PIE_VERSION=1.6.4

FROM ghcr.io/php/pie:${PIE_VERSION}-bin AS pie

FROM php:${PHP_VERSION}-apache

# Use the default development php.ini configuration
RUN mv "$PHP_INI_DIR/php.ini-development" "$PHP_INI_DIR/php.ini"

# Tools, and the libraries the PHP extensions are built with and run on
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        bzip2 \
        git \
        less \
        mariadb-client \
        nano \
        openssh-client \
        unzip \
        wget \
        zip \
        libbz2-dev \
        libcurl4-gnutls-dev \
        libedit-dev \
        libenchant-2-dev \
        libffi-dev \
        libfreetype6-dev \
        libgmp-dev \
        libicu-dev \
        libjpeg62-turbo-dev \
        libkrb5-dev \
        libldap2-dev \
        libmemcached-dev \
        libonig-dev \
        libpcre2-dev \
        libpng-dev \
        libpq-dev \
        libsnmp-dev \
        libsodium-dev \
        libsqlite3-dev \
        libtidy-dev \
        libwebp-dev \
        libxml2-dev \
        libxrender1 \
        libxslt1-dev \
        libzip-dev \
        zlib1g-dev \
        # Only for pspell, which is built here for PHP up to 8.3, and for
        # compiling more extensions (amqp, mcrypt, odbc) in containers and
        # images based on this one
        libmcrypt-dev \
        libpspell-dev \
        librabbitmq-dev \
        unixodbc-dev \
    && rm -rf /var/lib/apt/lists/*

# Extensions bundled with PHP
RUN docker-php-ext-configure gd --enable-gd --with-freetype --with-jpeg --with-webp \
    && docker-php-ext-configure ldap --with-libdir=lib/x86_64-linux-gnu/ \
    && docker-php-ext-install -j"$(nproc)" \
        bcmath \
        bz2 \
        calendar \
        dba \
        dl_test \
        enchant \
        exif \
        ffi \
        gd \
        gettext \
        gmp \
        intl \
        ldap \
        mysqli \
        pcntl \
        pdo_mysql \
        pdo_pgsql \
        pgsql \
        shmop \
        snmp \
        soap \
        sockets \
        sysvmsg \
        sysvsem \
        sysvshm \
        tidy \
        xsl \
        zip

# Compiled into the PHP images up to 8.5, but not from 8.6 on
RUN php -m | grep -qx mbstring || docker-php-ext-install -j"$(nproc)" mbstring

# Bundled extensions that only some PHP versions need, set in docker-bake.hcl
ARG EXTRA_EXTENSIONS=
RUN [ -z "$EXTRA_EXTENSIONS" ] || docker-php-ext-install -j"$(nproc)" $EXTRA_EXTENSIONS

# Other extensions, installed with PIE (https://github.com/php/pie), since
# there is no pecl command in the PHP images from 8.6 on. docker-bake.hcl
# overrides these versions where a PHP version needs other ones. They are
# pinned: to update an extension, change its version and rebuild the image.
COPY --from=pie /pie /usr/local/bin/pie
ARG APCU_VERSION=5.2.0
ARG IGBINARY_VERSION=3.2.17RC1
ARG MEMCACHED_VERSION=3.4.0
ARG MONGODB_VERSION=2.6.0
ARG PCOV_VERSION=1.0.12
ARG REDIS_VERSION=6.4.0
ARG XDEBUG_VERSION=3.5.3
RUN set -e; \
    for extension in \
        "apcu/apcu:${APCU_VERSION}" \
        "igbinary/igbinary:${IGBINARY_VERSION}" \
        "php-memcached/php-memcached:${MEMCACHED_VERSION}" \
        "mongodb/mongodb-extension:${MONGODB_VERSION}" \
        "pecl/pcov:${PCOV_VERSION}" \
        "phpredis/phpredis:${REDIS_VERSION}" \
        "xdebug/xdebug:${XDEBUG_VERSION}" \
    ; do \
        pie install --no-interaction "$extension"; \
    done; \
    rm -rf /root/.pie/*/vendor /root/.composer /tmp/*

# Directories for configuration mounted from the host
RUN mkdir -p \
    "$PHP_INI_DIR/conf.d/custom" \
    "$PHP_INI_DIR/conf.d/from-host" \
    /var/www/src \
    /etc/apache2/config-from-host \
    /etc/apache2/shared-config-from-host
ENV PHP_INI_SCAN_DIR=":$PHP_INI_DIR/conf.d/custom:$PHP_INI_DIR/conf.d/from-host"

# Change uid and gid of apache to docker user uid/gid
RUN usermod -u 1000 www-data && groupmod -g 1000 www-data

# Composer and global code quality tools. The lower bounds make the build fail,
# instead of silently installing an ancient release, when a tool doesn't support
# the PHP version yet. Permissions are set in the same layer as the files, since
# changing them in a later one would store the files twice.
ENV COMPOSER_HOME=/composer
ENV COMPOSER_ALLOW_SUPERUSER=1
ENV PATH=$PATH:/composer/vendor/bin
RUN mkdir -p /composer \
    && curl -sSf https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer \
    && composer global config --no-plugins allow-plugins.dealerdirect/phpcodesniffer-composer-installer true \
    && composer global require --no-interaction --no-progress \
        "dealerdirect/phpcodesniffer-composer-installer:>=1" \
        "friendsofphp/php-cs-fixer:>=3.90" \
        "pheromone/phpcs-security-audit:>=2" \
        "phpmd/phpmd:>=2.15" \
        "phpstan/phpstan:>=2" \
        "phpunit/phpunit:>=11" \
        "squizlabs/php_codesniffer:>=4" \
        "vimeo/psalm:>=6" \
    && composer clear-cache \
    && mkdir -p /composer/cache \
    && chown -R www-data:www-data /composer \
    && chmod -R 777 /composer

# Apache modules and configuration
RUN a2enmod rewrite ssl headers proxy proxy_http
RUN cat >> /etc/apache2/apache2.conf <<'EOF'

# Global server name directive
ServerName 127.0.0.1

# Include the configurations from the host machine
IncludeOptional config-from-host/*.conf
IncludeOptional shared-config-from-host/*.conf

# Leave Authorization header available.
SetEnvIf Authorization "(.*)" HTTP_AUTHORIZATION=$1
EOF

# Set timezone
RUN ln -sf /usr/share/zoneinfo/Europe/Zagreb /etc/localtime
