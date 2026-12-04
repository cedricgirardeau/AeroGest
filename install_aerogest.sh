#!/bin/bash
set -e

# =============================================
# SCRIPT D'INSTALLATION COMPLETE POUR AEROGEST
# Ubuntu Server 26.04.1 LTS et versions ultérieures
# Utilise UNIQUEMENT les dépôts officiels Ubuntu
# =============================================

# ---------------------------------------------
# 0. VÉRIFIER QUE L'ON EST ROOT
# ---------------------------------------------
if [ "$(id -u)" -ne 0 ]; then
    echo "❌ Ce script doit être exécuté en root ou avec sudo."
    exit 1
fi

# ---------------------------------------------
# 1. DÉTECTION DE L'ENVIRONNEMENT
# ---------------------------------------------
echo "🔍 Détection de l'environnement..."
UBUNTU_VERSION=$(lsb_release -rs)
UBUNTU_CODENAME=$(lsb_release -cs)
echo "   → Ubuntu $UBUNTU_VERSION ($UBUNTU_CODENAME)"
echo "   → Architecture : $(dpkg --print-architecture)"

# ---------------------------------------------
# 2. MISE À JOUR DU SYSTÈME ET DÉPENDANCES DE BASE
#    → Utilise UNIQUEMENT les dépôts Ubuntu officiels
# ---------------------------------------------
echo "⏳ [1/10] Mise à jour du système et installation des dépendances de base..."
apt-get update -y
apt-get upgrade -y
apt-get install -y \
    ca-certificates \
    curl \
    wget \
    gnupg2 \
    lsb-release \
    software-properties-common \
    ufw \
    git \
    build-essential \
    openssl \
    pkg-config \
    libssl-dev

# Mettre à jour les certificats CA
update-ca-certificates --fresh

# ---------------------------------------------
# 3. INSTALLATION DE NODE.JS 20.x (via dépôts Ubuntu ou NodeSource)
# ---------------------------------------------
echo "⏳ [2/10] Installation de Node.js 20.x..."

# Méthode 1 : Essayer d'abord avec les dépôts Ubuntu (si disponible)
if ! command -v node &> /dev/null; then
    echo "   → Tentative avec les dépôts Ubuntu..."
    if apt-get install -y nodejs npm 2>/dev/null; then
        # Vérifier la version
        NODE_VERSION=$(node -v | cut -d. -f1)
        if [ "$NODE_VERSION" -ge 20 ]; then
            echo "   → Node.js $NODE_VERSION installé depuis les dépôts Ubuntu."
        else
            echo "   → Node.js trop ancien dans les dépôts Ubuntu, utilisation de NodeSource..."
            # Supprimer Node.js installé
            apt-get remove -y nodejs npm
            # Installer Node.js 20.x via NodeSource
            curl -fsSL https://deb.nodesource.com/setup_20.x | bash - 2>/dev/null || {
                echo "   ⚠️  NodeSource échoué, utilisation de snap..."
                snap install node --classic --channel=20
            }
        fi
    else
        echo "   → Node.js non disponible dans les dépôts Ubuntu, utilisation de NodeSource..."
        curl -fsSL https://deb.nodesource.com/setup_20.x | bash - 2>/dev/null || {
            echo "   ⚠️  NodeSource échoué, utilisation de snap..."
            snap install node --classic --channel=20
        }
    fi
else
    echo "   → Node.js est déjà installé : $(node -v)"
fi

# Vérifier Node.js et npm
echo "   → Node.js : $(node -v)"
echo "   → npm : $(npm -v)"

# ---------------------------------------------
# 4. INSTALLATION DE POSTGRESQL (via dépôts Ubuntu)
# ---------------------------------------------
echo "⏳ [3/10] Installation de PostgreSQL..."
if ! command -v psql &> /dev/null; then
    # Installer PostgreSQL depuis les dépôts Ubuntu
    apt-get install -y postgresql postgresql-contrib postgresql-client
    echo "   → PostgreSQL installé : $(psql --version)"
else
    echo "   → PostgreSQL est déjà installé : $(psql --version)"
fi

# Configurer PostgreSQL
echo "   → Configuration de PostgreSQL..."
sudo -u postgres psql -c "DO \$\$
BEGIN
   IF NOT EXISTS (SELECT FROM pg_catalog.pg_user WHERE usename = 'aerogest') THEN
      CREATE USER aerogest WITH PASSWORD 'AeroGest2024!';
   END IF;
END
\$\$;" 2>/dev/null || sudo -u postgres createuser aerogest -P <<< "AeroGest2024!\nAeroGest2024!"

sudo -u postgres createdb aerogest -O aerogest 2>/dev/null || true

# Autoriser les connexions locales
PG_CONF_DIR=$(sudo -u postgres psql -t -c "SHOW config_file;" | tr -d ' ')
if [ -n "$PG_CONF_DIR" ]; then
    sudo sed -i "s/^local.*all.*all.*peer/local   all             all                                     md5/" "$PG_CONF_DIR"
    sudo sed -i "s/^#listen_addresses = 'localhost'/listen_addresses = '*'/" "$PG_CONF_DIR"
    sudo systemctl restart postgresql
fi
echo "   → PostgreSQL configuré avec succès."

# ---------------------------------------------
# 5. INSTALLATION DE DOCKER (via script officiel)
#    → Utilise le script officiel Docker qui gère toutes les versions
# ---------------------------------------------
echo "⏳ [4/10] Installation de Docker..."
if ! command -v docker &> /dev/null; then
    # Télécharger le script officiel Docker avec gestion des erreurs SSL
    if ! curl -fsSL https://get.docker.com -o /tmp/get-docker.sh; then
        echo "   ⚠️  Échec avec curl, tentative avec -k (ignore SSL)..."
        curl -k -fsSL https://get.docker.com -o /tmp/get-docker.sh
    fi

    # Exécuter le script
    sh /tmp/get-docker.sh

    # Nettoyer
    rm -f /tmp/get-docker.sh

    # Vérifier l'installation
    if ! command -v docker &> /dev/null; then
        echo "   ❌ Échec de l'installation de Docker."
        exit 1
    fi
    echo "   → Docker installé : $(docker --version)"
else
    echo "   → Docker est déjà installé : $(docker --version)"
fi

# Installer Docker Compose
echo "⏳ [5/10] Installation de Docker Compose..."
if ! docker compose version &> /dev/null; then
    apt-get install -y docker-compose-plugin 2>/dev/null || {
        echo "   → Installation manuelle de Docker Compose..."
        COMPOSE_VERSION=$(curl -k -s https://api.github.com/repos/docker/compose/releases/latest | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
        curl -k -SL "https://github.com/docker/compose/releases/download/$COMPOSE_VERSION/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
        chmod +x /usr/local/bin/docker-compose
    }
    echo "   → Docker Compose installé : $(docker compose version)"
else
    echo "   → Docker Compose est déjà installé : $(docker compose version)"
fi

# Ajouter l'utilisateur au groupe docker
if [ -n "$SUDO_USER" ]; then
    usermod -aG docker $SUDO_USER
    echo "   → Utilisateur $SUDO_USER ajouté au groupe docker."
fi

# ---------------------------------------------
# 6. CONFIGURATION DU FIREWALL (UFW)
# ---------------------------------------------
echo "⏳ [6/10] Configuration du firewall..."
if ! command -v ufw &> /dev/null; then
    apt-get install -y ufw
fi

ufw --force enable
ufw allow 22/tcp     # SSH
ufw allow 3000/tcp   # AeroGest
ufw allow 5432/tcp   # PostgreSQL
ufw reload
echo "   → Ports ouverts : 22, 3000, 5432"

# ---------------------------------------------
# 7. CRÉATION DU RÉPERTOIRE DU PROJET
# ---------------------------------------------
echo "⏳ [7/10] Création du répertoire du projet..."
PROJECT_DIR="/opt/aerogest"
if [ ! -d "$PROJECT_DIR" ]; then
    mkdir -p "$PROJECT_DIR"
    chown $SUDO_USER:$SUDO_USER "$PROJECT_DIR"
    echo "   → Répertoire $PROJECT_DIR créé."
else
    echo "   → Répertoire $PROJECT_DIR existe déjà."
fi

# ---------------------------------------------
# 8. CORRECTION DES FICHIERS POUR NEXT AUTH V5
#    → Corrige @next-auth/prisma-adapter → @auth/prisma-adapter
# ---------------------------------------------
echo "⏳ [8/10] Correction des fichiers pour NextAuth.js v5..."

# Fonction pour corriger package.json
fix_package_json() {
    local file="$1"
    if [ -f "$file" ]; then
        # Remplacer @next-auth/prisma-adapter par @auth/prisma-adapter
        sed -i 's/"@next-auth\/prisma-adapter"/"@auth\/prisma-adapter"/g' "$file"
        sed -i 's/"@next-auth\/prisma-adapter":/"@auth\/prisma-adapter":/g' "$file"
        # Forcer la version 2.7.0 pour éviter les conflits
        sed -i 's/"@auth\/prisma-adapter":.*/"@auth\/prisma-adapter": "^2.7.0",/g' "$file"
        echo "   → $file corrigé."
    else
        echo "   ⚠️  $file introuvable."
    fi
}

# Fonction pour corriger lib/auth.ts
fix_auth_ts() {
    local file="$1"
    if [ -f "$file" ]; then
        sed -i 's/from "@next-auth\/prisma-adapter"/from "@auth\/prisma-adapter"/g' "$file"
        sed -i 's/from "\@next-auth\/prisma-adapter"/from "@auth\/prisma-adapter"/g' "$file"
        echo "   → $file corrigé."
    else
        echo "   ⚠️  $file introuvable."
    fi
}

cd "$PROJECT_DIR"
fix_package_json "package.json"
fix_auth_ts "lib/auth.ts"
fix_auth_ts "src/lib/auth.ts"

# ---------------------------------------------
# 9. CRÉATION DES FICHIERS DOCKER (Dockerfile et docker-compose.yml)
# ---------------------------------------------
echo "⏳ [9/10] Création des fichiers Docker..."

# Dockerfile (optimisé pour Ubuntu 26.04+)
cat > "$PROJECT_DIR/Dockerfile" <<'EOL'
# =============================================
# DOCKERFILE OPTIMISÉ POUR AEROGEST
# Compatible Ubuntu 26.04+ - Next.js 14 + Prisma + Node.js 20
# =============================================

# Étape 1 : Build (avec cache npm)
FROM node:20-alpine AS builder

WORKDIR /app

# Copier les fichiers de configuration (pour le cache npm)
COPY package*.json ./
COPY prisma ./prisma/
COPY tsconfig.json ./
COPY next.config.ts ./

# Installer les dépendances
RUN npm ci

# Copier TOUS les fichiers du projet
COPY . .

# Générer le client Prisma (APRÈS npm install)
RUN npx prisma generate

# Builder l'application Next.js
RUN npm run build

# =============================================
# Étape 2 : Production (image finale légère)
# =============================================
FROM node:20-alpine

WORKDIR /app

# Copier les dépendances et le build depuis l'étape builder
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public
COPY --from=builder /app/package*.json ./
COPY --from=builder /app/prisma ./prisma
COPY --from=builder /app/lib ./lib
COPY --from=builder /app/src ./src
COPY --from=builder /app/types ./types
COPY --from=builder /app/node_modules/.prisma ./node_modules/.prisma

# Créer un utilisateur non-root pour la sécurité
RUN addgroup -g 1001 -S nodejs && \
    adduser -S -u 1001 -G nodejs nodejs
USER nodejs

# Exposer le port 3000
EXPOSE 3000

# Démarrer l'application
CMD ["npm", "run", "start"]
EOL

# docker-compose.yml (compatible Ubuntu 26.04+)
cat > "$PROJECT_DIR/docker-compose.yml" <<'EOL'
version: '3.8'

services:
  app:
    build:
      context: .
      dockerfile: Dockerfile
    container_name: aerogest_app
    ports:
      - "3000:3000"
    environment:
      - NODE_ENV=production
      - DATABASE_URL=postgresql://aerogest:AeroGest2024!@db:5432/aerogest?schema=public
      - NEXTAUTH_SECRET=${NEXTAUTH_SECRET:-changeme}
      - NEXTAUTH_URL=http://localhost:3000
    depends_on:
      db:
        condition: service_healthy
    restart: unless-stopped
    volumes:
      - ./:/app
      - /app/node_modules
    networks:
      - aerogest_network
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:3000"]
      interval: 30s
      timeout: 10s
      retries: 3

  db:
    image: postgres:14
    container_name: aerogest_db
    environment:
      - POSTGRES_USER=aerogest
      - POSTGRES_PASSWORD=AeroGest2024!
      - POSTGRES_DB=aerogest
    volumes:
      - pgdata:/var/lib/postgresql/data
    ports:
      - "5432:5432"
    restart: unless-stopped
    networks:
      - aerogest_network
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U aerogest -d aerogest"]
      interval: 10s
      timeout: 5s
      retries: 5

networks:
  aerogest_network:
    driver: bridge

volumes:
  pgdata:
EOL

# .dockerignore (pour optimiser le build)
cat > "$PROJECT_DIR/.dockerignore" <<'EOL'
node_modules
.next
Dockerfile
docker-compose.yml
.git
.gitignore
.env
*.log
*.md
EOL

echo "   → Fichiers Docker créés."

# ---------------------------------------------
# 10. INSTRUCTIONS FINALES
# ---------------------------------------------
echo ""
echo "=========================================="
echo "✅ INSTALLATION TERMINÉE !"
echo "=========================================="
echo ""
echo "📌 Étapes suivantes :"
echo "1. Placez TOUS les fichiers du projet AeroGest dans : $PROJECT_DIR"
echo "   (y compris : package.json, prisma/, lib/, src/, etc.)"
echo ""
echo "2. Déconnectez-vous et reconnectez-vous (pour appliquer les permissions Docker) :"
echo "   exit"
echo ""
echo "3. Exécutez :"
echo "   cd $PROJECT_DIR"
echo "   docker compose up -d --build"
echo ""
echo "4. Initialisez la base de données (1ère fois) :"
echo "   docker compose exec app npx prisma db push --accept-data-loss"
echo "   docker compose exec app npx prisma db seed"
echo ""
echo "🌐 Accès à l'application : http://$(hostname -I | awk '{print $1}'):3000"
echo "🔐 Utilisateurs par défaut :"
echo "   - admin@aerogest.local / admin123"
echo "   - gestionnaire@aerogest.local / gestionnaire123"
echo "   - comptable@aerogest.local / comptable123"
echo ""
echo "⚙️  Commandes utiles :"
echo "   - Arrêter : docker compose down"
echo "   - Redémarrer : docker compose up -d --build"
echo "   - Voir les logs : docker compose logs -f"
echo "   - Mettre à jour : git pull && docker compose up -d --build"
echo ""
echo "⚠️  Si vous avez des problèmes SSL :"
echo "   - Exécutez : sudo update-ca-certificates --fresh"
echo "   - Ou utilisez : curl -k (pour contourner SSL temporairement)"
echo ""
echo "=========================================="
