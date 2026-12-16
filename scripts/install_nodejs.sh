#!/bin/bash
set -e

# =============================================
# SCRIPT D'INSTALLATION POUR AEROGEST (CT Node.js)
# Proxmox VE + TurnKey Debian 13 (Node.js 19.1.1)
# =============================================

# 1. Vérifier que l'on est root
if [ "$(id -u)" -ne 0 ]; then
    echo "❌ Ce script doit être exécuté en root."
    exit 1
fi

# 2. Mettre à jour le système
echo "⏳ [1/8] Mise à jour du système..."
apt-get update -y
apt-get upgrade -y

# 3. Installer les dépendances nécessaires
echo "⏳ [2/8] Installation des dépendances..."
apt-get install -y \
    git \
    curl \
    wget \
    build-essential \
    openssl \
    pkg-config \
    libssl-dev \
    python3 \
    python3-pip \
    ufw

# 4. Vérifier Node.js (devrait être déjà installé via TurnKey)
echo "⏳ [3/8] Vérification de Node.js..."
if ! command -v node &> /dev/null; then
    echo "❌ Node.js n'est pas installé. Ce conteneur doit être basé sur TurnKey Node.js 19.1.1."
    exit 1
fi
echo "✅ Node.js : $(node -v)"
echo "✅ npm : $(npm -v)"

# 5. Créer le répertoire du projet
echo "⏳ [4/8] Création du répertoire du projet..."
PROJECT_DIR="/opt/aerogest"
if [ ! -d "$PROJECT_DIR" ]; then
    mkdir -p "$PROJECT_DIR"
    chown $SUDO_USER:$SUDO_USER "$PROJECT_DIR"
fi

# 6. Copier les fichiers du projet (à faire manuellement ou via scp)
echo "⏳ [5/8] Copiez les fichiers du projet dans $PROJECT_DIR"
echo "   Exemple : scp -r /chemin/local/aerogest/* root@$(hostname):$PROJECT_DIR"

# 7. Installer les dépendances npm
echo "⏳ [6/8] Installation des dépendances npm..."
cd "$PROJECT_DIR"
npm install

# 8. Configurer l'application
echo "⏳ [7/8] Configuration de l'application..."
# Créer .env si absent
if [ ! -f ".env" ]; then
    cat > .env <<'EOL'
# Configuration de la base de données (remplacez par l'IP de votre CT PostgreSQL)
DATABASE_URL="postgresql://aerogest:AeroGest2024!@192.168.1.101:5432/aerogest?schema=public"
NEXTAUTH_SECRET=$(openssl rand -hex 32)
NEXTAUTH_URL=http://$(hostname -I | awk '{print $1}'):3000
EOL
fi

# 9. Initialiser la base de données
echo "⏳ [8/8] Initialisation de la base de données..."
npx prisma generate
npx prisma db push --accept-data-loss
npx prisma db seed

# 10. Créer un service systemd
echo "⏳ [9/8] Création du service systemd..."
cat > /etc/systemd/system/aerogest.service <<'EOL'
[Unit]
Description=AeroGest Application
After=network.target

[Service]
User=root
WorkingDirectory=$PROJECT_DIR
ExecStart=/usr/bin/npm run start
Restart=always
RestartSec=10
Environment=NODE_ENV=production
EnvironmentFile=$PROJECT_DIR/.env

[Install]
WantedBy=multi-user.target
EOL

systemctl daemon-reload
systemctl enable aerogest
# systemctl start aerogest  # Décommentez pour démarrer immédiatement

echo ""
echo "=========================================="
echo "✅ INSTALLATION TERMINÉE SUR LE CT NODE.JS !"
echo "=========================================="
echo ""
echo "📌 Étapes suivantes :"
echo "1. Copiez les fichiers du projet dans $PROJECT_DIR"
echo "2. Modifiez .env avec l'IP de votre CT PostgreSQL"
echo "3. Démarrez l'application : systemctl start aerogest"
echo "4. Accédez à l'application : http://$(hostname -I | awk '{print $1}'):3000"
echo ""
echo "🔐 Utilisateurs par défaut :"
echo "   - admin@aerogest.local / admin123"
echo "   - gestionnaire@aerogest.local / gestionnaire123"
echo "   - comptable@aerogest.local / comptable123"
