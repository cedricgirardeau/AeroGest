#!/bin/bash
set -e

# =============================================
# SCRIPT D'INSTALLATION CORRIGÉ POUR AEROGEST
# Ubuntu Server 24.04 LTS - Méthode Docker officielle
# =============================================

# ---------------------------------------------
# 0. VÉRIFIER QUE L'ON EST ROOT
# ---------------------------------------------
if [ "$(id -u)" -ne 0 ]; then
    echo "❌ Ce script doit être exécuté en root ou avec sudo."
    exit 1
fi

# ---------------------------------------------
# 1. MISE À JOUR DES CERTIFICATS ET DÉPENDANCES
# ---------------------------------------------
echo "⏳ [1/9] Mise à jour des certificats et dépendances..."
apt-get update -y
apt-get install -y ca-certificates curl wget gnupg2 lsb-release ufw software-properties-common
update-ca-certificates --fresh

# ---------------------------------------------
# 2. INSTALLATION DE DOCKER (MÉTHODE OFFICIELLE)
#    → On utilise EXCLUSIVEMENT le script officiel Docker
#    → On évite apt car docker.io est obsolète sur Ubuntu 24.04
# ---------------------------------------------
echo "⏳ [2/9] Installation de Docker via le script officiel..."

if ! command -v docker &> /dev/null; then
    # Télécharger et exécuter le script officiel Docker
    # Utilisation de -k pour contourner les erreurs SSL si nécessaire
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
        echo "   ❌ Échec de l'installation de Docker. Vérifiez votre connexion Internet."
        exit 1
    fi
    echo "   → Docker installé : $(docker --version)"
else
    echo "   → Docker est déjà installé : $(docker --version)"
fi

# ---------------------------------------------
# 3. INSTALLATION DE DOCKER COMPOSE PLUGIN
#    → Sur Ubuntu 24.04, docker-compose-plugin est dans les dépôts
# ---------------------------------------------
echo "⏳ [3/9] Installation de Docker Compose Plugin..."
if ! docker compose version &> /dev/null; then
    # Méthode 1 : Via apt (recommandé pour Ubuntu 24.04)
    if apt-get install -y docker-compose-plugin 2>/dev/null; then
        echo "   → Docker Compose installé via apt : $(docker compose version)"
    else
        # Méthode 2 : Téléchargement manuel
        echo "   → Installation manuelle de Docker Compose..."
        COMPOSE_VERSION=$(curl -k -s https://api.github.com/repos/docker/compose/releases/latest | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
        curl -k -SL "https://github.com/docker/compose/releases/download/$COMPOSE_VERSION/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
        chmod +x /usr/local/bin/docker-compose
        echo "   → Docker Compose installé manuellement : $(docker-compose --version)"
    fi
else
    echo "   → Docker Compose est déjà installé : $(docker compose version)"
fi

# ---------------------------------------------
# 4. AJOUT DE L'UTILISATEUR AU GROUPE DOCKER
# ---------------------------------------------
echo "⏳ [4/9] Configuration des permissions Docker..."
if [ -n "$SUDO_USER" ]; then
    usermod -aG docker $SUDO_USER
    echo "   → Utilisateur $SUDO_USER ajouté au groupe docker."
    echo "   ⚠️  Déconnectez-vous et reconnectez-vous pour appliquer les changements."
else
    echo "   ⚠️  Aucun utilisateur SUDO_USER détecté. Ajoutez manuellement votre utilisateur au groupe docker."
fi

# ---------------------------------------------
# 5. CONFIGURATION DU FIREWALL (UFW)
# ---------------------------------------------
echo "⏳ [5/9] Configuration du firewall..."
if ! command -v ufw &> /dev/null; then
    apt-get install -y ufw
fi

# Activer UFW si ce n'est pas déjà fait
if ! ufw status | grep -q "Status: active"; then
    ufw --force enable
fi

# Ouvrir les ports nécessaires
ufw allow 22/tcp     # SSH
ufw allow 3000/tcp   # AeroGest
ufw allow 5432/tcp   # PostgreSQL (optionnel)
ufw reload
echo "   → Ports ouverts : 22 (SSH), 3000 (AeroGest), 5432 (PostgreSQL)"

# ---------------------------------------------
# 6. CRÉATION DU RÉPERTOIRE DU PROJET
# ---------------------------------------------
echo "⏳ [6/9] Création du répertoire du projet..."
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
echo "⏳ [7/9] Correction des fichiers pour NextAuth.js v5..."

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
# 8. CRÉATION DES FICHIERS DOCKER
# ---------------------------------------------
echo "⏳ [8/9] Création des fichiers Docker..."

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
# 9. INSTRUCTIONS FINALES
# ---------------------------------------------
echo ""
echo "=========================================="
echo "✅ INSTALLATION TERMINÉE !"
echo "=========================================="
echo ""
echo "📌 Étapes suivantes :"
echo "1. Placez les fichiers du projet AeroGest dans : $PROJECT_DIR"
echo "2. Déconnectez-vous et reconnectez-vous (pour appliquer les permissions Docker)"
echo "3. Exécutez :"
echo "   cd $PROJECT_DIR"
echo "   docker compose up -d --build"
echo "4. Initialisez la base de données :"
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
