#!/bin/bash
set -e

# =============================================
# SCRIPT D'INSTALLATION ULTIME POUR AEROGEST
# Ubuntu Server 24.04 LTS - Avec gestion SSL robuste
# =============================================

# ---------------------------------------------
# 0. VÉRIFIER QUE L'ON EST ROOT
# ---------------------------------------------
if [ "$(id -u)" -ne 0 ]; then
    echo "❌ Ce script doit être exécuté en root ou avec sudo."
    exit 1
fi

# ---------------------------------------------
# 1. DÉTECTION DES PROBLÈMES SSL ET CONFIGURATION
# ---------------------------------------------
echo "⏳ [1/10] Configuration SSL et mise à jour des certificats..."

# Mettre à jour les certificats CA
apt-get update -y
apt-get install -y ca-certificates curl wget gnupg2 lsb-release ufw software-properties-common
update-ca-certificates --fresh

# Créer un wrapper pour curl qui ignore les erreurs SSL si nécessaire
create_curl_wrapper() {
    cat > /usr/local/bin/curl-ssl <<'EOL'
#!/bin/bash
# Wrapper pour curl qui ignore les erreurs SSL si nécessaire
if curl --version &>/dev/null; then
    if curl -fsSL https://www.google.com &>/dev/null; then
        # Si Google est accessible sans erreur SSL, utiliser curl normal
        curl "$@"
    else
        # Sinon, utiliser curl avec -k (ignore SSL)
        echo "⚠️  Problème SSL détecté, utilisation de curl avec --insecure"
        curl -k "$@"
    fi
else
    echo "❌ curl n'est pas installé"
    exit 1
fi
EOL
    chmod +x /usr/local/bin/curl-ssl
}

create_curl_wrapper

# Remplacer temporairement curl par notre wrapper
export PATH="/usr/local/bin:$PATH"
alias curl='curl-ssl'

# ---------------------------------------------
# 2. INSTALLATION DE DOCKER (AVEC GESTION SSL)
# ---------------------------------------------
echo "⏳ [2/10] Installation de Docker..."

if ! command -v docker &> /dev/null; then
    echo "   → Téléchargement de la clé GPG Docker..."

    # Méthode 1 : Essayer avec curl-ssl (notre wrapper)
    if ! curl-ssl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.gpg; then
        echo "   ⚠️  Échec avec curl, tentative avec wget..."
        if ! wget -q -O /etc/apt/keyrings/docker.gpg https://download.docker.com/linux/ubuntu/gpg; then
            echo "   ❌ Impossible de télécharger la clé GPG Docker. Vérifiez votre connexion Internet."
            exit 1
        fi
    fi

    chmod a+r /etc/apt/keyrings/docker.gpg

    # Ajouter le dépôt Docker
    echo "   → Ajout du dépôt Docker..."
    ARCH=$(dpkg --print-architecture)
    CODENAME=$(lsb_release -cs)
    echo "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu ${CODENAME} stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

    # Mise à jour des paquets
    apt-get update -y

    # Installation de Docker
    echo "   → Installation des paquets Docker..."
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

    # Vérifier l'installation
    if ! command -v docker &> /dev/null; then
        echo "   ❌ Échec de l'installation de Docker."
        exit 1
    fi
    echo "   → Docker installé : $(docker --version)"
else
    echo "   → Docker est déjà installé : $(docker --version)"
fi

# ---------------------------------------------
# 3. INSTALLATION DE DOCKER COMPOSE
# ---------------------------------------------
echo "⏳ [3/10] Installation de Docker Compose..."
if ! docker compose version &> /dev/null; then
    apt-get install -y docker-compose-plugin
    echo "   → Docker Compose installé : $(docker compose version)"
else
    echo "   → Docker Compose est déjà installé : $(docker compose version)"
fi

# ---------------------------------------------
# 4. CONFIGURATION DU FIREWALL
# ---------------------------------------------
echo "⏳ [4/10] Configuration du firewall..."
if ! command -v ufw &> /dev/null; then
    apt-get install -y ufw
fi

ufw --force enable
ufw allow 22/tcp
ufw allow 3000/tcp
ufw allow 5432/tcp
ufw reload
echo "   → Ports ouverts : 22, 3000, 5432"

# ---------------------------------------------
# 5. CRÉATION DU RÉPERTOIRE DU PROJET
# ---------------------------------------------
echo "⏳ [5/10] Création du répertoire du projet..."
PROJECT_DIR="/opt/aerogest"
if [ ! -d "$PROJECT_DIR" ]; then
    mkdir -p "$PROJECT_DIR"
    chown $SUDO_USER:$SUDO_USER "$PROJECT_DIR"
fi

# ---------------------------------------------
# 6. CORRECTION DES FICHIERS POUR NEXT AUTH V5
# ---------------------------------------------
echo "⏳ [6/10] Correction des fichiers pour NextAuth.js v5..."

fix_package_json() {
    local file="$1"
    if [ -f "$file" ]; then
        sed -i 's/"@next-auth\/prisma-adapter"/"@auth\/prisma-adapter"/g' "$file"
        sed -i 's/"@next-auth\/prisma-adapter":/"@auth\/prisma-adapter":/g' "$file"
        sed -i 's/"@auth\/prisma-adapter":.*/"@auth\/prisma-adapter": "^2.7.0",/g' "$file"
    fi
}

fix_auth_ts() {
    local file="$1"
    if [ -f "$file" ]; then
        sed -i 's/from "@next-auth\/prisma-adapter"/from "@auth\/prisma-adapter"/g' "$file"
    fi
}

cd "$PROJECT_DIR"
fix_package_json "package.json"
fix_auth_ts "lib/auth.ts"
fix_auth_ts "src/lib/auth.ts"

# ---------------------------------------------
# 7. CRÉATION DES FICHIERS DOCKER
# ---------------------------------------------
echo "⏳ [7/10] Création des fichiers Docker..."

# Dockerfile
cat > "$PROJECT_DIR/Dockerfile" <<'EOL'
FROM node:20-alpine AS builder

WORKDIR /app

COPY package*.json ./
COPY prisma ./prisma/
COPY tsconfig.json ./
COPY next.config.ts ./

RUN npm ci

COPY . .

RUN npx prisma generate

RUN npm run build

FROM node:20-alpine

WORKDIR /app

COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public
COPY --from=builder /app/package*.json ./
COPY --from=builder /app/prisma ./prisma
COPY --from=builder /app/lib ./lib
COPY --from=builder /app/src ./src
COPY --from=builder /app/types ./types

RUN addgroup -g 1001 -S nodejs && \
    adduser -S -u 1001 -G nodejs nodejs
USER nodejs

EXPOSE 3000

CMD ["npm", "run", "start"]
EOL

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
      db:
        condition: service_healthy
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

# ---------------------------------------------
# 8. CONFIGURATION PROXY (SI NÉCESSAIRE)
# ---------------------------------------------
echo "⏳ [8/10] Configuration du proxy (si nécessaire)..."
if [ -n "$http_proxy" ] || [ -n "$HTTP_PROXY" ]; then
    echo "   → Proxy détecté : $http_proxy"
    mkdir -p /etc/systemd/system/docker.service.d
    cat > /etc/systemd/system/docker.service.d/http-proxy.conf <<EOL
[Service]
Environment="HTTP_PROXY=$http_proxy"
Environment="HTTPS_PROXY=$http_proxy"
Environment="NO_PROXY=localhost,127.0.0.1,10.0.0.0/8,192.168.0.0/16"
EOL
    systemctl daemon-reload
    systemctl restart docker
fi

# ---------------------------------------------
# 9. TEST DE CONNEXION
# ---------------------------------------------
echo "⏳ [9/10] Test de connexion à Docker Hub..."
if ! docker pull --quiet hello-world 2>/dev/null; then
    echo "   ⚠️  Problème de connexion à Docker Hub. Essayez :"
    echo "      - Vérifiez votre connexion Internet"
    echo "      - Configurez un proxy si nécessaire (export http_proxy=...)"
    echo "      - Utilisez 'docker pull --insecure-registry' si vous avez un registry privé"
fi

# ---------------------------------------------
# 10. INSTRUCTIONS FINALES
# ---------------------------------------------
echo ""
echo "=========================================="
echo "✅ INSTALLATION TERMINÉE !"
echo "=========================================="
echo ""
echo "📌 Étapes suivantes :"
echo "1. Placez les fichiers du projet dans $PROJECT_DIR"
echo "2. Déconnectez-vous et reconnectez-vous (pour les permissions Docker)"
echo "3. Exécutez :"
echo "   cd $PROJECT_DIR"
echo "   docker compose up -d --build"
echo "4. Initialisez la base de données :"
echo "   docker compose exec app npx prisma db push --accept-data-loss"
echo "   docker compose exec app npx prisma db seed"
echo ""
echo "🌐 Accès : http://$(hostname -I | awk '{print $1}'):3000"
echo "🔐 Utilisateurs : admin@aerogest.local / admin123"
echo ""
echo "⚠️  Si vous avez un proxy, configurez-le avec :"
echo "   export http_proxy=http://votre-proxy:port"
echo "   export https_proxy=http://votre-proxy:port"
echo "   export no_proxy=localhost,127.0.0.1"
echo ""
