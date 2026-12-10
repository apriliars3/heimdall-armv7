FROM debian:bookworm-slim

ARG HEIMDALL_VERSION=v2.8.5
ENV DEBIAN_FRONTEND=noninteractive \
    COMPOSER_ALLOW_SUPERUSER=1

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl unzip \
 && curl -sSLo /tmp/sury.deb https://packages.sury.org/debsuryorg-archive-keyring.deb \
 && dpkg -i /tmp/sury.deb && rm /tmp/sury.deb \
 && echo "deb [signed-by=/usr/share/keyrings/deb.sury.org-php.gpg] https://packages.sury.org/php/ bookworm main" > /etc/apt/sources.list.d/php.list \
 && apt-get update && apt-get install -y --no-install-recommends \
      apache2 libapache2-mod-php8.4 php8.4-cli php8.4-curl php8.4-gd \
      php8.4-mbstring php8.4-xml php8.4-zip php8.4-bcmath php8.4-sqlite3 php8.4-intl \
 && a2enmod rewrite \
 && echo "ServerName localhost" > /etc/apache2/conf-available/servername.conf \
 && a2enconf servername \
 && printf '<VirtualHost *:80>\n  DocumentRoot /var/www/html/public\n  <Directory /var/www/html/public>\n    AllowOverride All\n    Require all granted\n  </Directory>\n  ErrorLog /dev/stderr\n  CustomLog /dev/stdout combined\n</VirtualHost>\n' > /etc/apache2/sites-available/000-default.conf \
 && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html
RUN rm -f index.html \
 && curl -fsSL https://github.com/linuxserver/Heimdall/archive/refs/tags/${HEIMDALL_VERSION}.tar.gz \
      | tar xz --strip-components=1 \
 && composer install --no-dev --optimize-autoloader --no-interaction --prefer-dist \
 && cp -r storage/app/public /opt/storage-public-default \
 && mkdir -p app/SupportedApps \
 && chown -R www-data:www-data /var/www/html

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

VOLUME /config
EXPOSE 80
ENTRYPOINT ["/entrypoint.sh"]
CMD ["apache2ctl", "-D", "FOREGROUND"]
