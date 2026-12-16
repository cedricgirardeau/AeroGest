#!/bin/bash
set -e

# =============================================
# SCRIPT DE CONFIGURATION RÉSEAU POUR PROXMOX
# Pour les conteneurs AeroGest (Node.js + PostgreSQL)
# =============================================

echo "🔍 Configuration réseau pour Proxmox VE..."
echo "Ce script vous guide pour configurer le réseau entre vos conteneurs."

# 1. Récupérer les IPs des conteneurs
echo ""
echo "⏳ [1/4] Récupérer les adresses IP des conteneurs..."
echo "   Exécutez cette commande sur votre hôte Proxmox pour lister les CTs :"
echo "   pct list"
echo ""
echo "   Notez les IDs et IPs des conteneurs :"
echo "   - CT Node.js : ID = ? , IP = ?"
echo "   - CT PostgreSQL : ID = ? , IP = ?"

# 2. Configurer le réseau
echo ""
echo "⏳ [2/4] Configurer le réseau..."
echo "   Assurez-vous que les deux conteneurs sont sur le MÊME réseau Proxmox (ex: vmbr0)."
echo "   Vous pouvez vérifier avec :"
echo "   pct config <ID> | grep net0"

# 3. Tester la connectivité
echo ""
echo "⏳ [3/4] Tester la connectivité..."
echo "   Depuis le CT Node.js, testez la connexion à PostgreSQL :"
echo "   sudo apt install -y postgresql-client"
echo "   psql -h <IP_POSTGRESQL> -U aerogest -d aerogest -c \"SELECT 1;\""
echo "   (Mot de passe : AeroGest2024!)"

# 4. Configurer .env sur le CT Node.js
echo ""
echo "⏳ [4/4] Configurer .env sur le CT Node.js..."
echo "   Dans /opt/aerogest/.env, modifiez DATABASE_URL avec l'IP du CT PostgreSQL :"
echo "   DATABASE_URL=\"postgresql://aerogest:AeroGest2024!@<IP_POSTGRESQL>:5432/aerogest?schema=public\""

echo ""
echo "✅ Configuration réseau terminée !"
echo "   Vous pouvez maintenant démarrer l'application sur le CT Node.js."
