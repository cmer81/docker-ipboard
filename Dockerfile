# Go tools used by the provisioning scripts, rebuilt from source with the latest Go
# release: the binaries shipped in webdevops/toolbox are built with an outdated Go
# toolchain (gosu 1.10 / go1.7, go-replace with a vulnerable stdlib).
FROM golang:alpine AS tools

ARG GOSU_VERSION=1.20
ARG GO_REPLACE_VERSION=27.9.0

ENV CGO_ENABLED=0

RUN set -eux \
    && apk add --no-cache git \
    && git clone --quiet --depth 1 --branch "${GOSU_VERSION}" https://github.com/tianon/gosu.git /src/gosu \
    && cd /src/gosu \
    && go build -trimpath -ldflags '-d -w' -o /out/gosu . \
    && git clone --quiet --depth 1 --branch "${GO_REPLACE_VERSION}" https://github.com/webdevops/go-replace.git /src/go-replace \
    && cd /src/go-replace \
    && go build -trimpath \
        -ldflags "-X main.gitTag=${GO_REPLACE_VERSION} -X main.gitCommit=$(git rev-parse --short HEAD) -s -w" \
        -o /out/go-replace . \
    && /out/gosu --version \
    && /out/go-replace --version

FROM php:8.5-fpm-alpine

ENV WEB_DOCUMENT_ROOT=/app \
    WEB_DOCUMENT_INDEX=index.php \
    WEB_ALIAS_DOMAIN=*.vm \
    WEB_PHP_TIMEOUT=600 \
    WEB_PHP_SOCKET=""
ENV WEB_PHP_SOCKET="127.0.0.1:9000"
ENV SERVICE_NGINX_CLIENT_MAX_BODY_SIZE="50m"

ENV APPLICATION_USER=application \
    APPLICATION_GROUP=application \
    APPLICATION_PATH=/app \
    APPLICATION_UID=1000 \
    APPLICATION_GID=1000

ENV DOCKER_CONF_HOME=/opt/docker/ \
    LOG_STDOUT="" \
    LOG_STDERR=""

# Baselayout copy (from staged image): helper scripts from webdevops/toolbox,
# Go binaries from the tools stage above
COPY --from=webdevops/toolbox /baselayout/usr/local/bin/* /usr/local/bin/
COPY --from=tools /out/gosu /sbin/gosu
COPY --from=tools /out/go-replace /usr/local/bin/go-replace

COPY conf/ /opt/docker/

RUN set -x \
    # Init bootstrap
    # System update
    && /usr/local/bin/apk-upgrade \
    # Install base stuff
    && apk-install \
        bash \
        ca-certificates \
        openssl \
    && update-ca-certificates \
    && /usr/local/bin/generate-dockerimage-info \
    ## Fix su execution (eg for tests)
    && mkdir -p /etc/pam.d/ \
    && echo 'auth sufficient pam_rootok.so' >> /etc/pam.d/su

RUN set -x \
    # Install services
    && chmod +x /opt/docker/bin/* \
    && apk-install \
    && apk add nginx \
    && generate-dockerimage-info
    

RUN set -x \
    # Install services
    && chmod +x /opt/docker/bin/* \
    && apk-install \
        supervisor \
        wget \
        curl \
        vim \
        sed \
        tzdata \
        busybox-suid
    

RUN set -x \
    && apk-install shadow \
    && apk-install \
        # Install common tools
        zip \
        unzip \
        bzip2 \
        drill \
        ldns \
        openssh-client \
        rsync \
        patch \
        git
    

RUN set -x \
    # Install php environment
    && apk-install \
        imagemagick \
        graphicsmagick \
        ghostscript \
        jpegoptim \
        pngcrush \
        optipng \
        pngquant \
        vips \
        rabbitmq-c \
        c-client \
        # Libraries
        libldap \
        icu-libs \
        libintl \
        libpq \
        libxslt \
        libzip \
        libmemcached \
        yaml \
        # Build dependencies
        linux-headers \
        autoconf \
        g++ \
        make \
        libtool \
        pcre-dev \
        gettext-dev \
        freetype-dev \
        libjpeg-turbo-dev \
        libpng-dev \
        vips-dev \
        krb5-dev \
        openssl-dev \
        imap-dev \
        imagemagick-dev \
        rabbitmq-c-dev \
        openldap-dev \
        icu-dev \
        postgresql-dev \
        libxml2-dev \
        pcre-dev \
        libxslt-dev \
        libzip-dev \
        libmemcached-dev \
        yaml-dev \
    # Install extensions
    && PKG_CONFIG_PATH=/usr/local docker-php-ext-configure intl \
    && docker-php-ext-configure gd --with-jpeg --with-freetype --with-webp \
    && docker-php-ext-configure ldap \
    && docker-php-ext-install \
        bcmath \
        bz2 \
        calendar \
        exif \
        ffi \
        intl \
        gettext \
        ldap \
        mysqli \
        pcntl \
        pdo_mysql \
        pdo_pgsql \
        pgsql \
        soap \
        sockets \
        sysvmsg \
        sysvsem \
        sysvshm \
        shmop \
        xsl \
        zip \
        gd \
    # Install extensions
    && pecl install apcu \
    && pecl install yaml \
    && pecl install redis \
    && pecl install amqp \
    && pecl install imagick \
    # IMAP was unbundled from PHP core in 8.4, install it from PECL
    && printf "/usr\nyes\n" | PHP_OPENSSL=yes pecl install imap \
    && docker-php-ext-enable \
        apcu \
        yaml \
        redis \
        amqp \
        imap \
        imagick \
    # Uninstall dev and header packages
    && apk del -f --purge \
        autoconf \
        linux-headers \
        g++ \
        make \
        libtool \
        pcre-dev \
        gettext-dev \
        freetype-dev \
        libjpeg-turbo-dev \
        libpng-dev \
        vips-dev \
        krb5-dev \
        openssl-dev \
        imap-dev \
        rabbitmq-c-dev \
        imagemagick-dev \
        openldap-dev \
        icu-dev \
        postgresql-dev \
        libxml2-dev \
        pcre-dev \
        libxslt-dev \
        libzip-dev \
        libmemcached-dev \
        yaml-dev \
    && rm -f /usr/local/etc/php-fpm.d/zz-docker.conf \
    # && curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin/ --filename=composer2 \
    # && curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin/ --filename=composer1 --1 \
    # && ln -sf /usr/local/bin/composer2 /usr/local/bin/composer \
    # Enable services
    && docker-run-bootstrap \
    && docker-service enable syslog \
    && docker-service enable cron
    


EXPOSE 80 443

ENTRYPOINT ["/entrypoint"]
CMD ["supervisord"]