#!/bin/bash

# =============================================
# SCRIPT D'INSTALLATION COMPLETE POUR AEROGEST
# Ubuntu 22.04/20.04 - PostgreSQL + Node.js + AeroGest
# =============================================

set -e  # Arrête le script en cas d'erreur

# ---------------------------------------------
# 1. MISE À JOUR DU SYSTÈME
# ---------------------------------------------
echo "⏳ [1/7] Mise à jour du système..."
apt-get update -y
apt-get upgrade -y
apt-get install -y curl wget gnupg2 software-properties-common

# ---------------------------------------------
# 2. INSTALLATION DE NODE.JS 20.x (LTS)
# ---------------------------------------------
echo "⏳ [2/7] Installation de Node.js 20.x..."
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs
apt-get install -y npm
# Vérification
node -v
npm -v

# ---------------------------------------------
# 3. INSTALLATION DE POSTGRESQL 14
# ---------------------------------------------
echo "⏳ [3/7] Installation de PostgreSQL 14..."
# Ajout du dépôt officiel PostgreSQL
sh -c 'echo "deb [arch=amd64] http://apt.postgresql.org/pub/repos/apt $(lsb_release -cs)-pgdg main" > /etc/apt/sources.list.d/pgdg.list'
wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | apt-key add -
apt-get update -y
apt-get install -y postgresql-14 postgresql-client-14 postgresql-contrib-14

# ---------------------------------------------
# 4. CONFIGURATION DE POSTGRESQL
# ---------------------------------------------
echo "⏳ [4/7] Configuration de PostgreSQL..."

# Créer l'utilisateur et la base de données AeroGest
sudo -u postgres psql -c "CREATE USER aerogest WITH PASSWORD 'AeroGest2024!';"
sudo -u postgres psql -c "CREATE DATABASE aerogest WITH OWNER aerogest;"
sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE aerogest TO aerogest;"

# Autoriser les connexions locales (mdp)
sudo sed -i "s/^local.*all.*all.*peer/local   all             all                                     md5/" /etc/postgresql/14/main/pg_hba.conf
sudo sed -i "s/^#listen_addresses = 'localhost'/listen_addresses = '*'/" /etc/postgresql/14/main/postgresql.conf

# Redémarrer PostgreSQL
systemctl restart postgresql

# ---------------------------------------------
# 5. INSTALLATION DES DÉPENDANCES PROJET
# ---------------------------------------------
echo "⏳ [5/7] Installation des dépendances du projet..."

# Se positionner dans le répertoire du projet (à adapter)
PROJECT_DIR="/opt/aerogest"
if [ ! -d "$PROJECT_DIR" ]; then
    echo "⚠️  Répertoire $PROJECT_DIR non trouvé. Veuillez placer le projet dans ce dossier ou modifier PROJECT_DIR."
    exit 1
fi

cd "$PROJECT_DIR"

# Installer les dépendances npm
echo "Installation des packages npm..."
npm install

# ---------------------------------------------
# 6. CONFIGURATION DE L'APPLICATION
# ---------------------------------------------
echo "⏳ [6/7] Configuration de l'application..."

# Créer le fichier .env à partir de .env.example
if [ ! -f ".env" ]; then
    cp .env.example .env
fi

# Remplacer les valeurs par défaut dans .env
sed -i "s|DATABASE_URL=.*|DATABASE_URL=\"postgresql://aerogest:AeroGest2024!@localhost:5432/aerogest?schema=public\"|" .env
sed -i "s|NEXTAUTH_SECRET=.*|NEXTAUTH_SECRET=$(openssl rand -hex 32)|" .env
sed -i "s|NEXTAUTH_URL=.*|NEXTAUTH_URL=http://localhost:3000|" .env

# Microsoft Entra ID (à configurer manuellement après)
echo "⚠️  Configurez manuellement dans .env :"
echo "   - MICROSOFT_CLIENT_ID"
echo "   - MICROSOFT_CLIENT_SECRET"
echo "   - MICROSOFT_TENANT_ID"

# ---------------------------------------------
# 7. INITIALISATION DE LA BASE DE DONNÉES
# ---------------------------------------------
echo "⏳ [7/7] Initialisation de la base de données..."

# Générer le client Prisma
npx prisma generate

# Appliquer le schéma à PostgreSQL
npx prisma db push --accept-data-loss

# Remplir la base avec les données initiales
npx prisma db seed

# ---------------------------------------------
# 8. CRÉATION D'UN SERVICE SYSTEMCTL (OPTIONNEL)
# ---------------------------------------------
echo "⏳ [8/7] Création d'un service systemd (optionnel)..."

cat > /etc/systemd/system/aerogest.service <<EOL
[Unit]
Description=AeroGest Application
After=network.target postgresql.service

[Service]
User=root
WorkingDirectory=$PROJECT_DIR
ExecStart=/usr/bin/npm run start
Restart=always
RestartSec=10
StandardOutput=syslog
StandardError=syslog
Environment=NODE_ENV=production
EnvironmentFile=$PROJECT_DIR/.env

[Install]
WantedBy=multi-user.target
EOL

systemctl daemon-reload
systemctl enable aerogest
# systemctl start aerogest  # Décommentez pour démarrer immédiatement

# ---------------------------------------------
# RÉSULTAT
# ---------------------------------------------
echo ""
echo "✅ ========================================="
echo "✅ INSTALLATION TERMINÉE !"
echo "✅ ========================================="
echo ""
echo "📊 Base de données : PostgreSQL 14 (port 5432)"
echo "   - Utilisateur : aerogest"
echo "   - Mot de passe : AeroGest2024!"
echo "   - Base : aerogest"
echo ""
echo "🚀 Pour démarrer l'application :"
echo "   cd $PROJECT_DIR"
echo "   npm run dev          # Mode développement (port 3000)"
echo "   # OU"
echo "   systemctl start aerogest  # Mode production (service)"
echo ""
echo "🌐 Accès : http://<IP_SERVEUR>:3000"
echo ""
echo "🔐 Utilisateurs par défaut :"
echo "   - admin@aerogest.local / admin123"
echo "   - gestionnaire@aerogest.local / gestionnaire123"
echo "   - comptable@aerogest.local / comptable123"
echo ""
echo "⚠️  N'OUBLIEZ PAS DE :"
echo "   1. Configurer MICROSOFT_CLIENT_ID/SECRET dans .env"
echo "   2. Ouvrir le port 3000 dans le firewall (ufw allow 3000)"
echo "   3. Sécuriser PostgreSQL pour la production"
echo ""
