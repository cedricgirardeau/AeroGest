#!/bin/bash
set -e

# =============================================
# SCRIPT D'INSTALLATION POUR AEROGEST
# Ubuntu "questing" - Utilise les dépôts officiels
# =============================================

# 1. Vérifier que l'on est root
if [ "$(id -u)" -ne 0 ]; then
    echo "❌ Ce script doit être exécuté en root."
    exit 1
fi

# 2. Mettre à jour le système
echo "⏳ [1/6] Mise à jour du système..."
sudo apt update -y
sudo apt upgrade -y

# 3. Installer Docker depuis les dépôts Ubuntu "questing"
echo "⏳ [2/6] Installation de Docker et Docker Compose..."
sudo apt install -y \
    docker.io \
    docker-compose-v2 \
    docker-buildx \
    docker-doc

# Vérifier Docker
if ! command -v docker &> /dev/null; then
    echo "❌ Échec de l'installation de Docker."
    exit 1
fi
echo "✅ Docker installé : $(docker --version)"
echo "✅ Docker Compose installé : $(docker compose version)"

# 4. Ajouter l'utilisateur au groupe docker
echo "⏳ [3/6] Configuration des permissions Docker..."
if [ -n "$SUDO_USER" ]; then
    usermod -aG docker $SUDO_USER
    echo "✅ Utilisateur $SUDO_USER ajouté au groupe docker."
fi

# 5. Configurer le firewall (UFW)
echo "⏳ [4/6] Configuration du firewall..."
if ! command -v ufw &> /dev/null; then
    sudo apt install -y ufw
fi
ufw --force enable
ufw allow 22/tcp     # SSH
ufw allow 3000/tcp   # AeroGest
ufw allow 5432/tcp   # PostgreSQL
ufw reload
echo "✅ Ports ouverts : 22, 3000, 5432"

# 6. Créer le répertoire du projet
echo "⏳ [5/6] Préparation du projet..."
PROJECT_DIR="/opt/aerogest"
mkdir -p "$PROJECT_DIR"
chown $SUDO_USER:$SUDO_USER "$PROJECT_DIR"
echo "✅ Répertoire $PROJECT_DIR créé."

# 7. Installer Node.js et PostgreSQL depuis les dépôts Ubuntu
echo "⏳ [6/6] Installation de Node.js et PostgreSQL..."
sudo apt install -y \
    nodejs \
    npm \
    postgresql \
    postgresql-contrib

# Vérifier Node.js
echo "✅ Node.js : $(node -v)"
echo "✅ npm : $(npm -v)"
echo "✅ PostgreSQL : $(psql --version)"

echo ""
echo "=========================================="
echo "✅ INSTALLATION TERMINÉE !"
echo "=========================================="
echo ""
echo "📌 Étapes suivantes :"
echo "1. Déconnectez-vous et reconnectez-vous (pour les permissions Docker)."
echo "2. Placez les fichiers du projet dans $PROJECT_DIR."
echo "3. Corrigez les fichiers pour NextAuth v5 :"
echo "   - Remplacez '@next-auth/prisma-adapter' par '@auth/prisma-adapter' dans package.json"
echo "   - Remplacez les imports dans lib/auth.ts"
echo "4. Installez les dépendances npm :"
echo "   cd $PROJECT_DIR && npm install"
echo "5. Initialisez la base de données :"
echo "   npx prisma db push --accept-data-loss && npx prisma db seed"
echo "6. Démarrez l'application :"
echo "   npm run dev"
echo ""
echo "🌐 Accès : http://$(hostname -I | awk '{print $1}'):3000"
echo "🔐 Utilisateurs : admin@aerogest.local / admin123"
