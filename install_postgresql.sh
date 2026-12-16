#!/bin/bash
set -e

# =============================================
# SCRIPT D'INSTALLATION POUR POSTGRESQL
# Proxmox VE + TurnKey Debian 13 (PostgreSQL 19.1.1)
# =============================================

# 1. Vérifier que l'on est root
if [ "$(id -u)" -ne 0 ]; then
    echo "❌ Ce script doit être exécuté en root."
    exit 1
fi

# 2. Mettre à jour le système
echo "⏳ [1/6] Mise à jour du système..."
apt-get update -y
apt-get upgrade -y

# 3. Vérifier PostgreSQL (devrait être déjà installé via TurnKey)
echo "⏳ [2/6] Vérification de PostgreSQL..."
if ! command -v psql &> /dev/null; then
    echo "❌ PostgreSQL n'est pas installé. Ce conteneur doit être basé sur TurnKey PostgreSQL 19.1.1."
    exit 1
fi
echo "✅ PostgreSQL : $(psql --version)"

# 4. Configurer PostgreSQL
echo "⏳ [3/6] Configuration de PostgreSQL..."
# Créer l'utilisateur et la base de données
sudo -u postgres psql -c "DO \$\$
BEGIN
   IF NOT EXISTS (SELECT FROM pg_catalog.pg_user WHERE usename = 'aerogest') THEN
      CREATE USER aerogest WITH PASSWORD 'AeroGest2024!';
   END IF;
END
\$\$;" 2>/dev/null || sudo -u postgres createuser aerogest -P <<< "AeroGest2024!\nAeroGest2024!"

sudo -u postgres createdb aerogest -O aerogest 2>/dev/null || true

# 5. Autoriser les connexions distantes
echo "⏳ [4/6] Autoriser les connexions distantes..."
PG_CONF=$(sudo -u postgres psql -t -c "SHOW config_file;" | tr -d ' ')
if [ -n "$PG_CONF" ]; then
    # Autoriser les connexions depuis le réseau local
    sudo sed -i "s/^#listen_addresses = 'localhost'/listen_addresses = '*'/" "$PG_CONF"
    sudo sed -i "s/^local.*all.*all.*peer/local   all             all                                     md5/" "$(dirname "$PG_CONF")/pg_hba.conf"
    sudo systemctl restart postgresql
fi

# 6. Configurer le firewall (UFW)
echo "⏳ [5/6] Configuration du firewall..."
if ! command -v ufw &> /dev/null; then
    apt-get install -y ufw
fi
ufw --force enable
ufw allow 22/tcp     # SSH
ufw allow 5432/tcp   # PostgreSQL
ufw reload
echo "✅ Ports ouverts : 22 (SSH), 5432 (PostgreSQL)"

# 7. Afficher les informations de connexion
echo ""
echo "=========================================="
echo "✅ CONFIGURATION POSTGRESQL TERMINÉE !"
echo "=========================================="
echo ""
echo "📌 Informations de connexion :"
echo "   - Hôte : $(hostname -I | awk '{print $1}')"
echo "   - Port : 5432"
echo "   - Utilisateur : aerogest"
echo "   - Mot de passe : AeroGest2024!"
echo "   - Base de données : aerogest"
echo ""
echo "🔧 Pour vous connecter depuis le CT Node.js :"
echo "   DATABASE_URL=\"postgresql://aerogest:AeroGest2024!@$(hostname -I | awk '{print $1}'):5432/aerogest?schema=public\""
