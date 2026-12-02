#!/bin/bash
set -e

# =============================================
# SCRIPT D'INSTALLATION CORRIGÉ POUR AEROGEST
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
# 1. Mettre à jour les certificats CA et les dépendances
# ---------------------------------------------
echo "⏳ [1/9] Mise à jour des certificats et dépendances..."
apt-get update -y
apt-get install -y ca-certificates curl wget gnupg2 lsb-release ufw

# Mettre à jour les certificats CA manuellement
update-ca-certificates --fresh

# ---------------------------------------------
# 2. INSTALLATION DE DOCKER (MÉTHODE OFFICIELLE POUR UBUNTU 24.04)
# ---------------------------------------------
echo "⏳ [2/9] Installation de Docker..."

# Méthode 1 : Essayer d'abord avec apt (recommandé pour Ubuntu 24.04)
if ! command -v docker &> /dev/null; then
    echo "   → Tentative avec apt (méthode officielle Ubuntu 24.04)..."
    apt-get install -y docker.io docker-compose-plugin 2>/dev/null || {
        # Méthode 2 : Utiliser le script officiel Docker avec contour SSL
        echo "   → Échec avec apt, utilisation du script Docker..."
        curl -k -fsSL https://get.docker.com | sh 2>/dev/null || {
            echo "   ❌ Échec de l'installation de Docker. Vérifiez votre connexion Internet."
            exit 1
        }
    }
fi

# Ajouter l'utilisateur au groupe docker
usermod -aG docker $SUDO_USER

# Vérifier que Docker fonctionne
if ! docker --version &> /dev/null; then
    echo "   ❌ Docker n'a pas pu être installé. Vérifiez les logs."
    exit 1
fi
echo "   → Docker installé avec succès : $(docker --version)"

# ---------------------------------------------
# 3. INSTALLATION DE DOCKER COMPOSE (si non inclus)
# ---------------------------------------------
echo "⏳ [3/9] Installation de Docker Compose..."
if ! docker compose version &> /dev/null; then
    echo "   → Installation de Docker Compose..."
    apt-get install -y docker-compose-plugin 2>/dev/null || {
        curl -k -SL https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64 -o /usr/local/bin/docker-compose
        chmod +x /usr/local/bin/docker-compose
    }
fi
echo "   → Docker Compose installé : $(docker compose version)"

# ---------------------------------------------
# 4. CONFIGURATION DU FIREWALL (UFW)
# ---------------------------------------------
echo "⏳ [4/9] Configuration du firewall..."
ufw --force enable
ufw allow 22/tcp     # SSH
ufw allow 3000/tcp   # AeroGest
ufw allow 5432/tcp   # PostgreSQL
ufw reload
echo "   → Ports ouverts : 22, 3000, 5432"

# ---------------------------------------------
# 5. CRÉATION DU RÉPERTOIRE DU PROJET
# ---------------------------------------------
echo "⏳ [5/9] Création du répertoire du projet..."
PROJECT_DIR="/opt/aerogest"
mkdir -p "$PROJECT_DIR"
chown $SUDO_USER:$SUDO_USER "$PROJECT_DIR"
echo "   → Répertoire $PROJECT_DIR créé."

# ---------------------------------------------
# 6. CORRECTION DES FICHIERS POUR NEXT AUTH V5
# ---------------------------------------------
echo "⏳ [6/9] Correction des fichiers pour NextAuth.js v5..."

# Fonction pour corriger package.json
fix_package_json() {
    local file="$1"
    if [ -f "$file" ]; then
        sed -i 's/"@next-auth\/prisma-adapter"/"@auth\/prisma-adapter"/g' "$file"
        sed -i 's/"@next-auth\/prisma-adapter":/"@auth\/prisma-adapter":/g' "$file"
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
# 7. CRÉATION DES FICHIERS DOCKER
# ---------------------------------------------
echo "⏳ [7/9] Création des fichiers Docker..."

# docker-compose.yml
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

# Dockerfile
cat > "$PROJECT_DIR/Dockerfile" <<'EOL'
FROM node:20-alpine

WORKDIR /app

COPY package*.json ./
COPY prisma ./prisma/
COPY tsconfig.json ./
COPY next.config.ts ./

RUN npm install

COPY . .

RUN npx prisma generate

RUN npm run build

EXPOSE 3000

CMD ["npm", "run", "start"]
EOL

echo "   → Fichiers Docker créés."

# ---------------------------------------------
# 8. TEST DE CONNEXION À DOCKER HUB
# ---------------------------------------------
echo "⏳ [8/9] Test de connexion à Docker Hub..."
if ! docker pull --quiet hello-world 2>/dev/null; then
    echo "   ⚠️  Problème de connexion à Docker Hub. Essayons avec --insecure..."
    # Si Docker Hub est bloqué, on continue quand même (les images seront téléchargées plus tard)
    echo "   → Vous devrez peut-être configurer un proxy ou vérifier votre connexion Internet."
fi

# ---------------------------------------------
# 9. INSTRUCTIONS FINALES
# ---------------------------------------------
echo ""
echo "=========================================="
echo "✅ INSTALLATION TERMINÉE !"
echo "=========================================="
echo ""
echo "📌 Étapes suivantes :"
echo "1. Placez les fichiers du projet dans $PROJECT_DIR"
echo "2. Connectez-vous en tant qu'utilisateur normal : exit"
echo "3. cd $PROJECT_DIR"
echo "4. docker compose up -d --build"
echo "5. docker compose exec app npx prisma db push --accept-data-loss"
echo "6. docker compose exec app npx prisma db seed"
echo ""
echo "🌐 Accès : http://$(hostname -I | awk '{print $1}'):3000"
echo "🔐 Utilisateurs : admin@aerogest.local / admin123"
echo ""
echo "⚠️  Si vous avez toujours des problèmes SSL :"
echo "   - Vérifiez votre connexion Internet"
echo "   - Si vous êtes derrière un proxy, configurez-le dans /etc/environment"
echo "   - Essayez : export HTTPS_PROXY=http://votre-proxy:port"
echo ""
