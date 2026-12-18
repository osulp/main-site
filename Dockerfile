FROM ghcr.io/osu-wams/php:8.3-apache AS production
COPY docker-wams-entry /usr/local/bin
ENV PATH="$PATH:/var/www/html/vendor/bin"
WORKDIR /var/www/html
USER www-data
COPY --chown=www-data:www-data . /var/www/html
ARG GITHUB_TOKEN=${GITHUB_TOKEN}
RUN composer config --global github-oauth.github.com ${GITHUB_TOKEN} \
  && composer install -o --no-dev
ARG GITHUB_TOKEN=
RUN mkdir -p /var/www/html/docroot/sites/default/files; \
  chown -R www-data:www-data /var/www/html/docroot/sites/default/files; \
  mkdir -p /var/www/files-private; \
  chown -R www-data:www-data /var/www/files-private;
VOLUME /var/www/html/docroot/sites/default/files
ENTRYPOINT [ "docker-wams-entry" ]
CMD [ "apache2-foreground" ]

FROM ghcr.io/osu-wams/php:8.3-apache-dev AS development
ARG SMTP_HOST=${SMTP_HOST}
COPY docker-wams-entry /usr/local/bin
ENV PATH="$PATH:/var/www/html/vendor/bin"
WORKDIR /var/www/html
COPY --from=production /var/www/html /var/www/html
ARG GITHUB_TOKEN=${GITHUB_TOKEN}
RUN composer config --global github-oauth.github.com ${GITHUB_TOKEN} \
  && composer require osulp/osulp-drupal-subtheme:dev-main#6d769fc2a4eac514d774e5778b72415e8b88c435 \
  && composer install -o
ARG GITHUB_TOKEN=
ENTRYPOINT [ "docker-wams-entry" ]
CMD [ "apache2-foreground" ]
