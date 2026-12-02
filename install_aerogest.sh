#!/bin/bash
set -e

# =============================================
# SCRIPT D'INSTALLATION COMPLETE POUR AEROGEST
# Ubuntu Server 24.04 LTS et ultérieur (avec Docker)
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
echo "   → Utilisateur actuel : $(whoami)"

# ---------------------------------------------
# 2. MISE À JOUR DU SYSTÈME
# ---------------------------------------------
echo "⏳ [1/8] Mise à jour du système..."
apt-get update -y
apt-get upgrade -y
apt-get install -y curl wget gnupg2 ca-certificates lsb-release ufw

# ---------------------------------------------
# 3. INSTALLATION DE DOCKER (MÉTHODE OFFICIELLE)
# ---------------------------------------------
echo "⏳ [2/8] Installation de Docker..."
if ! command -v docker &> /dev/null; then
    # Installer Docker via le script officiel
    curl -fsSL https://get.docker.com | sh

    # Ajouter l'utilisateur actuel au groupe docker
    usermod -aG docker $SUDO_USER
    echo "   → Docker installé avec succès."
else
    echo "   → Docker est déjà installé."
fi

# ---------------------------------------------
# 4. INSTALLATION DE DOCKER COMPOSE
# ---------------------------------------------
echo "⏳ [3/8] Installation de Docker Compose..."
if ! docker compose version &> /dev/null; then
    apt-get install -y docker-compose-plugin
    echo "   → Docker Compose installé avec succès."
else
    echo "   → Docker Compose est déjà installé."
fi

# ---------------------------------------------
# 5. CONFIGURATION DU FIREWALL (UFW)
# ---------------------------------------------
echo "⏳ [4/8] Configuration du firewall..."
# Activer UFW si ce n'est pas déjà fait
if ! ufw status | grep -q "Status: active"; then
    ufw --force enable
fi

# Ouvrir les ports nécessaires
ufw allow 22/tcp     # SSH
ufw allow 3000/tcp   # AeroGest (Next.js)
ufw allow 5432/tcp   # PostgreSQL (optionnel, pour accès externe)
ufw allow 80/tcp     # HTTP (optionnel)
ufw allow 443/tcp    # HTTPS (optionnel)

# Recharger UFW
ufw reload
echo "   → Ports ouverts : 22 (SSH), 3000 (AeroGest), 5432 (PostgreSQL)"

# ---------------------------------------------
# 6. CRÉATION DU RÉPERTOIRE DU PROJET
# ---------------------------------------------
echo "⏳ [5/8] Création du répertoire du projet..."
PROJECT_DIR="/opt/aerogest"
if [ ! -d "$PROJECT_DIR" ]; then
    mkdir -p "$PROJECT_DIR"
    chown $SUDO_USER:$SUDO_USER "$PROJECT_DIR"
    echo "   → Répertoire $PROJECT_DIR créé."
else
    echo "   → Répertoire $PROJECT_DIR existe déjà."
fi

# ---------------------------------------------
# 7. CORRECTION DES FICHIERS POUR NEXT AUTH V5
# ---------------------------------------------
echo "⏳ [6/8] Correction des fichiers pour NextAuth.js v5..."

# Fonction pour corriger package.json
fix_package_json() {
    local file="$1"
    if [ -f "$file" ]; then
        # Remplacer @next-auth/prisma-adapter par @auth/prisma-adapter
        sed -i 's/"@next-auth\/prisma-adapter"/"@auth\/prisma-adapter"/g' "$file"
        sed -i 's/"@next-auth\/prisma-adapter":/"@auth\/prisma-adapter":/g' "$file"

        # Forcer la version 2.7.0 pour éviter les conflits
        sed -i 's/"@auth\/prisma-adapter":.*/"@auth\/prisma-adapter": "^2.7.0",/g' "$file"

        echo "   → package.json corrigé."
    else
        echo "   ⚠️  Fichier $file introuvable."
    fi
}

# Fonction pour corriger lib/auth.ts
fix_auth_ts() {
    local file="$1"
    if [ -f "$file" ]; then
        # Remplacer les imports
        sed -i 's/from "@next-auth\/prisma-adapter"/from "@auth\/prisma-adapter"/g' "$file"
        sed -i 's/from "\@next-auth\/prisma-adapter"/from "@auth\/prisma-adapter"/g' "$file"

        # Remplacer les références dans le code
        sed -i 's/PrismaAdapter from "@next-auth/PrismaAdapter from "@auth/g' "$file"

        echo "   → lib/auth.ts corrigé."
    else
        echo "   ⚠️  Fichier $file introuvable."
    fi
}

# Appliquer les corrections
cd "$PROJECT_DIR"
fix_package_json "package.json"
fix_auth_ts "lib/auth.ts"
fix_auth_ts "src/lib/auth.ts"  # Au cas où le fichier est dans src/

# ---------------------------------------------
# 8. CRÉATION DU FICHIER DOCKER-COMPOSE.YML
# ---------------------------------------------
echo "⏳ [7/8] Création du fichier docker-compose.yml..."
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
      # Ajoutez ici vos variables Microsoft Entra ID si nécessaire
      # - MICROSOFT_CLIENT_ID=${MICROSOFT_CLIENT_ID}
      # - MICROSOFT_CLIENT_SECRET=${MICROSOFT_CLIENT_SECRET}
      # - MICROSOFT_TENANT_ID=${MICROSOFT_TENANT_ID}
    depends_on:
      - db
    restart: unless-stopped
    volumes:
      - ./:/app
      - /app/node_modules
    networks:
      - aerogest_network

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

networks:
  aerogest_network:
    driver: bridge

volumes:
  pgdata:
EOL
echo "   → docker-compose.yml créé."

# ---------------------------------------------
# 9. CRÉATION DU DOCKERFILE (SI NON EXISTANT)
# ---------------------------------------------
echo "⏳ [8/8] Création du Dockerfile..."
if [ ! -f "$PROJECT_DIR/Dockerfile" ]; then
    cat > "$PROJECT_DIR/Dockerfile" <<'EOL'
# Utiliser une image Node.js officielle
FROM node:20-alpine

# Définir le répertoire de travail
WORKDIR /app

# Copier les fichiers de configuration
COPY package*.json ./
COPY prisma ./prisma/
COPY tsconfig.json ./
COPY next.config.ts ./

# Installer les dépendances
RUN npm install

# Copier le reste de l'application
COPY . .

# Générer le client Prisma
RUN npx prisma generate

# Builder l'application
RUN npm run build

# Exposer le port 3000
EXPOSE 3000

# Démarrer l'application
CMD ["npm", "run", "start"]
EOL
    echo "   → Dockerfile créé."
else
    echo "   → Dockerfile existe déjà."
fi

# ---------------------------------------------
# 10. INSTRUCTIONS POUR L'UTILISATEUR
# ---------------------------------------------
echo ""
echo "=========================================="
echo "✅ INSTALLATION DE DOCKER TERMINÉE !"
echo "=========================================="
echo ""
echo "📌 Étapes suivantes :"
echo ""
echo "1️⃣  Placez les fichiers du projet AeroGest dans :"
echo "   📁 $PROJECT_DIR"
echo ""
echo "2️⃣  Connectez-vous en tant qu'utilisateur normal :"
echo "   🔄 exit  # (pour quitter le mode root)"
echo "   🔄 cd $PROJECT_DIR"
echo ""
echo "3️⃣  Construisez et démarrez les conteneurs :"
echo "   🐳 docker compose up -d --build"
echo ""
echo "4️⃣  Initialisez la base de données (1ère fois seulement) :"
echo "   🗃️  docker compose exec app npx prisma db push --accept-data-loss"
echo "   🗃️  docker compose exec app npx prisma db seed"
echo ""
echo "5️⃣  Accédez à l'application :"
echo "   🌐 http://$(hostname -I | awk '{print $1}'):3000"
echo ""
echo "🔐 Utilisateurs par défaut :"
echo "   - admin@aerogest.local / admin123"
echo "   - gestionnaire@aerogest.local / gestionnaire123"
echo "   - comptable@aerogest.local / comptable123"
echo ""
echo "⚙️  Pour arrêter l'application :"
echo "   🛑 docker compose down"
echo ""
echo "📝 Pour configurer Microsoft Entra ID (Office 365) :"
echo "   1. Editez docker-compose.yml"
echo "   2. Décommentez les lignes MICROSOFT_*"
echo "   3. Ajoutez vos identifiants depuis le portail Azure"
echo "   4. Redémarrez : docker compose down && docker compose up -d"
echo ""
echo "=========================================="
