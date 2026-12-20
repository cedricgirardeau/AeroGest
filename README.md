# 🚀 AeroGest - Système de Gestion Aéronautique

**AeroGest** est une application complète de gestion aéronautique conçue pour les aérodromes, les exploitants et les services de gestion des vols. Elle permet de gérer les aéronefs, les vols, les mouvements, la facturation et bien plus encore, tout en respectant les normes DGAC (Direction Générale de l'Aviation Civile).

---

## 📋 Table des Matières

- [📌 Prérequis](#prérequis)
- [🚀 Installation](#installation)
  - [Installation manuelle](#installation-manuelle)
  - [Installation avec Docker](#installation-avec-docker)
- [🔧 Configuration](#configuration)
- [📁 Structure du Projet](#structure-du-projet)
- [🛠️ Fonctionnalités](#fonctionnalités)
- [📊 Modules](#modules)
- [🔐 Authentification](#authentification)
- [📤 Export des Données](#export-des-données)
- [🎨 Interface Utilisateur](#interface-utilisateur)
- [📜 Licence](#licence)

---

## 📌 Prérequis

### Pour l'installation manuelle:
- **Système d'exploitation**: Ubuntu Server 24.04 LTS ou supérieur
- **PHP**: 8.2 ou supérieur
- **Extensions PHP**:
  - pdo_pgsql
  - mbstring
  - json
  - openssl
  - curl
  - xml
  - zip
- **Base de données**: PostgreSQL 14 ou supérieur
- **Serveur web**: Nginx ou Apache
- **Composer**: 2.0 ou supérieur
- **Outils**:
  - Git
  - curl
  - wget

### Pour l'installation avec Docker:
- Docker 20.10 ou supérieur
- Docker Compose 2.0 ou supérieur

---

## 🚀 Installation

### Installation manuelle

#### 1. Cloner le dépôt
```bash
git clone https://github.com/votre-utilisateur/aerogest.git
cd aerogest
