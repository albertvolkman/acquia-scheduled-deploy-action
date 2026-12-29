#!/usr/bin/env bash
set -euo pipefail

[[ "$PHP_VERSION" =~ ^[0-9]+\.[0-9]+$ ]] || { echo 'Expected a PHP major.minor version' >&2; exit 1; }
php="php$PHP_VERSION"
sudo add-apt-repository -y -n ppa:ondrej/php
sudo apt-get update -qq
sudo apt-get install -y --no-install-recommends apache2 acl default-mysql-client "$php-cli" "$php-fpm" "$php-mysql" "$php-curl" "$php-gd" "$php-intl" "$php-mbstring" "$php-xml" "$php-zip" "$php-bcmath" "$php-soap"
sudo update-alternatives --set php "/usr/bin/$php"

printf 'memory_limit=256M\n' | sudo tee "/etc/php/$PHP_VERSION/fpm/conf.d/99-behat.ini" > /dev/null
printf 'Listen 127.0.0.1:8080\n' | sudo tee /etc/apache2/ports.conf > /dev/null
sudo tee /etc/apache2/sites-available/000-default.conf > /dev/null <<EOF
<VirtualHost 127.0.0.1:8080>
  DocumentRoot /var/www/behat/docroot
  <Directory /var/www/behat/docroot>
    AllowOverride All
    Require all granted
  </Directory>
  <FilesMatch "\.php$">
    SetHandler "proxy:unix:/run/php/$php-fpm.sock|fcgi://localhost/"
  </FilesMatch>
</VirtualHost>
EOF
sudo a2enmod rewrite proxy_fcgi setenvif
sudo apache2ctl configtest
sudo systemctl restart "$php-fpm" apache2
