# =============================================================
# STAGE 1 — BUILD Angular
# Node.js installe les dépendances et compile l'app Angular
# =============================================================
FROM node:20-alpine AS builder

WORKDIR /app

# Copie package.json d'abord pour le cache Docker
COPY package*.json ./
RUN npm ci --legacy-peer-deps

# Copie tout le source Angular
COPY . .

# Build de production Angular (output dans /app/dist/frontend)
RUN npm run build -- --configuration production

# =============================================================
# STAGE 2 — RUNTIME avec Nginx
# Nginx sert les fichiers statiques générés par Angular
# =============================================================
FROM nginx:1.27-alpine

LABEL maintainer="Alaa RAMI <Alaa.RAMI@esprit.tn>"
LABEL description="Gestion des Projets - Angular Frontend"

# Copie la config Nginx personnalisée
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copie les fichiers Angular buildés depuis le stage précédent
COPY --from=builder /app/dist/frontend/browser /usr/share/nginx/html

# Port Nginx
EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
