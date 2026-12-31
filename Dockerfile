# syntax=docker/dockerfile:1

# --- Production Stage ---
FROM ghcr.io/osu-wams/php:8.3-apache AS production
COPY docker-wams-entry /usr/local/bin/
ENV PATH="$PATH:/var/www/html/vendor/bin"
WORKDIR /var/www/html

# Create writable directories as root so this layer caches permanently
RUN mkdir -p /var/www/html/docroot/sites/default/files /var/www/files-private /var/www/config/sync \
  && chown -R www-data:www-data /var/www/html /var/www/files-private /var/www/config/sync \
  && chmod 700 /var/www/config/sync

USER www-data

# 1. Install production dependencies using only lockfiles
COPY --chown=www-data:www-data composer.json composer.lock ./
COPY --chown=www-data:www-data patches ./patches
COPY --chown=www-data:www-data scripts ./scripts
RUN --mount=type=secret,id=GITHUB_TOKEN,env=GITHUB_TOKEN \
  COMPOSER_AUTH="{\"github-oauth\":{\"github.com\":\"${GITHUB_TOKEN}\"}}" \
  composer install -o --no-dev --no-interaction --no-progress

# 2. Copy application code and refresh optimized autoloader for local classes
COPY --chown=www-data:www-data . /var/www/html
RUN composer dump-autoload -o --no-dev

VOLUME /var/www/html/docroot/sites/default/files
ENTRYPOINT [ "docker-wams-entry" ]
CMD [ "apache2-foreground" ]

# --- Development Stage ---
FROM ghcr.io/osu-wams/php:8.3-apache-dev AS development
COPY docker-wams-entry /usr/local/bin/
ENV PATH="$PATH:/var/www/html/vendor/bin"
WORKDIR /var/www/html

RUN mkdir -p /var/www/html/docroot/sites/default/files /var/www/files-private /var/www/config/sync \
  && chown -R www-data:www-data /var/www/html /var/www/files-private /var/www/config/sync \
  && chmod 700 /var/www/config/sync

USER www-data

# 1. Reuse production vendor/ + lockfiles before copying source code
COPY --chown=www-data:www-data composer.json composer.lock ./
COPY --chown=www-data:www-data patches ./patches
COPY --chown=www-data:www-data scripts ./scripts
COPY --from=production --chown=www-data:www-data /var/www/html/vendor /var/www/html/vendor
RUN --mount=type=secret,id=GITHUB_TOKEN,env=GITHUB_TOKEN \
  COMPOSER_AUTH="{\"github-oauth\":{\"github.com\":\"${GITHUB_TOKEN}\"}}" \
  composer install -o --no-interaction --no-progress

# 2. Copy application code last
COPY --chown=www-data:www-data . /var/www/html
RUN composer dump-autoload -o

ENTRYPOINT [ "docker-wams-entry" ]
CMD [ "apache2-foreground" ]
