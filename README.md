🚀  **Aerogest est un logiciel de gestion de vols et de mouvementes aéronautique, pour les aérodromes qui saisissent en mode manuels ne disposant pas :**

**de connecteur à des services ADSB ou FLARM de systèmes de reconnaissance de d'immatriculation assisté par IA de système de reconnaissance d'immatriculation ou de callsign assisté par IA (UHF/VHF, téléphone, etc...)**

# 

# 🚀 Installation d'AeroGest sur Proxmox VE avec TurnKey

*Version : 1.0 - Compatible avec Debian 13 (Trixie) + TurnKey Node.js 19.1.1 / PostgreSQL 19.1.1*

---

---

## 📌 **Prérequis**

- **Proxmox VE** (version 8.x recommandée)
- **2 conteneurs LXC** :
    - 1 conteneur **TurnKey Node.js 19.1.1** (pour l'application)
    - 1 conteneur **TurnKey PostgreSQL 19.1.1** (pour la base de données)
- **Réseau** : Les deux conteneurs doivent être sur le **même réseau Proxmox** (ex: `vmbr0`)

---

---

## 🛠️ **Étape 1 : Créer les conteneurs Proxmox**

### 1.1 Télécharger les templates TurnKey

```
# Sur votre hôte Proxmox
pveam update
pveam download local debian-13-turnkey-nodejs_19.1.1-1_amd64.tar.zst
pveam download local debian-13-turnkey-postgresql_19.1.1-1_amd64.tar.zst

### 1.2 Créer le conteneur Node.js

pct create 101 \
  local:vztmpl/debian-13-turnkey-nodejs_19.1.1-1_amd64.tar.zst \
  --rootfs 8G \
  --cores 2 \
  --memory 2048 \
  --swap 1024 \
  --net0 name=vmbr0,ip=dhcp,bridge=vmbr0 \
  --hostname aerogest-nodejs \
  --password your-root-password

### 1.3 Créer le conteneur PostgreSQL

pct create 102 \
  local:vztmpl/debian-13-turnkey-postgresql_19.1.1-1_amd64.tar.zst \
  --rootfs 8G \
  --cores 2 \
  --memory 2048 \
  --swap 1024 \
  --net0 name=vmbr0,ip=dhcp,bridge=vmbr0 \
  --hostname aerogest-postgresql \
  --password your-root-password

### 1.4 Démarrer les conteneurs

pct start 101
pct start 102

### 1.5 Récupérer les adresses IP

pct list

## Étape 2 : Configurer le conteneur PostgreSQL

### 2.1 Se connecter au conteneur PostgreSQL

pct enter 102

### 2.2 Exécuter le script d'installation

wget -O install_postgresql.sh https://raw.githubusercontent.com/cedricgirardeau/AeroGest/main/scripts/install_postgresql.sh
chmod +x install_postgresql.sh
./install_postgresql.sh

### 2.3 Noter l'IP du conteneur PostgreSQL

hostname -I | awk '{print $1}'

#  Exemple : 192.168.1.102

### 3.2 Installer Git et dépendances

apt update && apt install -y git

### 3.3 Cloner ou copier les fichiers du projet

# Option 1 : Cloner depuis GitHub
git clone https://github.com/cedricgirardeau/AeroGest.git /opt/aerogest

# Option 2 : Copier depuis votre machine locale
# Sur votre machine locale :
# scp -r /chemin/vers/aerogest root@192.168.1.101:/opt/

### 3.4 Exécuter le script d'installation

wget -O install_nodejs.sh https://raw.githubusercontent.com/cedricgirardeau/AeroGest/main/scripts/install_nodejs.sh
chmod +x install_nodejs.sh
./install_nodejs.sh

### 3.5 Configurer .env avec l'IP de PostgreSQL

nano /opt/aerogest/.env

# Modifiez la ligne DATABASE_URL :

DATABASE_URL="postgresql://aerogest:AeroGest2024!@192.168.1.102:5432/aerogest?schema=public"
NEXTAUTH_SECRET=changeme  # Remplacez par une clé sécurisée
NEXTAUTH_URL=http://192.168.1.101:3000

### 3.6 Démarrer l'application

ystemctl start aerogest
systemctl enable aerogest

## Étape 4 : Tester l'installation

### 4.1 Vérifier que PostgreSQL est accessible

# Depuis le conteneur Node.js
apt install -y postgresql-client
psql -h 192.168.1.102 -U aerogest -d aerogest -c "SELECT 1;"
# Mot de passe : AeroGest2024!

### 4.2 Vérifier que l'application fonctionne

curl http://localhost:3000

### 4.3 Accéder à l'application

# Ouvrez un navigateur et accédez à 

http://192.168.1.101:3000

# Identifiants par défaut :

# admin@aerogest.local / admin123
# gestionnaire@aerogest.local / gestionnaire123
# comptable@aerogest.local / comptable123












```
