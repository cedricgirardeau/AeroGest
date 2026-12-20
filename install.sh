#!/bin/bash
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

if [ "$(id -u)" -ne 0 ]; then
    echo -e "${RED}❌ Ce script doit être exécuté en tant que root (sudo)${NC}"
    exit 1
fi

echo -e "${YELLOW}⏳ Mise à jour du système...${NC}"
apt-get update -y
apt-get upgrade -y

echo -e "${YELLOW}⏳ Installation des dépendances système...${NC}"
apt-get install -y curl wget git software-properties-common ca-certificates \
    php8.2 php8.2-cli php8.2-fpm php8.2-pgsql php8.2-mbstring \
    php8.2-json php8.2-openssl php8.2-curl php8.2-xml php8.2-zip \
    postgresql postgresql-contrib nginx certbot python3-certbot-nginx \
    supervisor unzip zip

echo -e "${YELLOW}⏳ Installation de Composer...${NC}"
php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');"
php composer-setup.php --install-dir=/usr/local/bin --filename=composer
rm composer-setup.php

echo -e "${YELLOW}⏳ Configuration de PostgreSQL...${NC}"
systemctl enable postgresql
systemctl start postgresql

sudo -u postgres psql -c "CREATE USER aerogest WITH PASSWORD 'aerogest2024';"
sudo -u postgres psql -c "CREATE DATABASE aerogest OWNER aerogest;"
sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE aerogest TO aerogest;"
sudo -u postgres psql -d aerogest -c "CREATE EXTENSION IF NOT EXISTS \"uuid-ossp\";"
sudo -u postgres psql -d aerogest -c "CREATE EXTENSION IF NOT EXISTS \"pgcrypto\";"

echo -e "${YELLOW}⏳ Configuration de PHP...${NC}"
cat > /etc/php/8.2/fpm/php.ini <<'EOF'
memory_limit = 512M
upload_max_filesize = 64M
post_max_size = 64M
max_execution_time = 300
date.timezone = Europe/Paris
EOF

systemctl restart php8.2-fpm

echo -e "${YELLOW}⏳ Configuration de Nginx...${NC}"
cat > /etc/nginx/sites-available/aerogest <<'EOF'
server {
    listen 80;
    server_name aerogest.local;
    root /var/www/aerogest/public;
    index index.php;
    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }
    location ~ \\.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php8.2-fpm.sock;
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        include fastcgi_params;
    }
    location ~ /\\.ht { deny all; }
}
EOF

ln -sf /etc/nginx/sites-available/aerogest /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl restart nginx

echo -e "${YELLOW}⏳ Configuration du pare-feu...${NC}"
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow 22/tcp
ufw --force enable

echo -e "${YELLOW}⏳ Installation de l'application...${NC}"
APP_DIR="/var/www/aerogest"
mkdir -p "$APP_DIR"
cp -r /workspace/aerogest/* "$APP_DIR/"
chown -R www-data:www-data "$APP_DIR"
chmod -R 755 "$APP_DIR"

cd "$APP_DIR" && composer install --no-dev --optimize-autoloader

echo -e "${YELLOW}⏳ Initialisation de la base de données...${NC}"
sudo -u postgres psql -d aerogest -f "$APP_DIR/migrations/001_create_database.sql"

echo -e "${GREEN}"
echo "✅ ============================================="
echo "✅ Installation terminée avec succès !"
echo "✅ ============================================="
echo ""
echo "📋 Résumé:"
echo "  - PostgreSQL: Installé et configuré"
echo "  - PHP 8.2: Installé avec toutes les extensions"
echo "  - Nginx: Configuré pour AeroGest"
echo "  - Application: Installée dans $APP_DIR"
echo ""
echo "🌐 Accès à l'application:"
echo "  URL: http://aerogest.local"
echo "  (Ajoutez '127.0.0.1 aerogest.local' à /etc/hosts)"
echo ""
echo "🔐 Utilisateurs par défaut:"
echo "  - admin@aerogest.local / admin123"
echo "  - gestionnaire@aerogest.local / gestionnaire123"
echo "  - comptable@aerogest.local / comptable123"
echo ""
echo "📖 Pour configurer SSL:"
echo "  sudo certbot --nginx -d aerogest.local"
echo "${NC}"
