# =============================================
# DOCKERFILE OPTIMISÉ POUR AEROGEST
# Ubuntu 24.04 LTS - Next.js 14 + Prisma + Node.js 20
# =============================================

# Étape 1 : Build (avec cache npm optimisé)
FROM node:20-alpine AS builder

# Définir le répertoire de travail
WORKDIR /app

# Copier les fichiers de configuration (pour le cache npm)
COPY package*.json ./
COPY prisma ./prisma/
COPY tsconfig.json ./
COPY next.config.ts ./
COPY .env .  # Fichier d'environnement (si nécessaire pour le build)

# Installer les dépendances (cache optimisé)
RUN npm ci --only=production && \
    npm cache clean --force

# Copier TOUS les fichiers du projet (y compris prisma/ et lib/)
COPY . .

# Générer le client Prisma (APRÈS npm install)
RUN npx prisma generate

# Builder l'application Next.js
RUN npm run build

# =============================================
# Étape 2 : Production (image finale légère)
# =============================================
FROM node:20-alpine AS production

WORKDIR /app

# Copier les dépendances et le build depuis l'étape builder
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public
COPY --from=builder /app/package*.json ./
COPY --from=builder /app/prisma ./prisma
COPY --from=builder /app/node_modules/.prisma ./node_modules/.prisma

# Copier les fichiers source (pour les logs et debugging)
COPY --from=builder /app/lib ./lib
COPY --from=builder /app/src ./src
COPY --from=builder /app/types ./types

# Installer les dépendances de production (si nécessaire)
RUN npm install --only=production

# Créer un utilisateur non-root pour la sécurité
RUN addgroup -g 1001 -S nodejs && \
    adduser -S -u 1001 -G nodejs nodejs
USER nodejs

# Exposer le port 3000
EXPOSE 3000

# Démarrer l'application
CMD ["npm", "run", "start"]
