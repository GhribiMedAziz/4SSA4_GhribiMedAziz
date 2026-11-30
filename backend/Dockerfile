# =============================================================
# STAGE 1 — BUILD
# On utilise une image Maven officielle pour compiler le projet
# et produire le JAR exécutable.
# Cette image intermédiaire ne sera PAS incluse dans l'image finale.
# =============================================================
FROM maven:3.9.6-eclipse-temurin-17 AS builder

# Répertoire de travail dans le conteneur de build
WORKDIR /app

# On copie d'abord uniquement le pom.xml pour profiter du cache Docker :
# Si les dépendances n'ont pas changé, Docker réutilise le cache
# et ne re-télécharge pas les JARs Maven à chaque build.
COPY pom.xml .
RUN mvn dependency:go-offline -B

# Maintenant on copie tout le code source
COPY src ./src

# On compile et package : produit target/backend-1.0.0.jar
# -DskipTests : on saute les tests ici (ils seront lancés par Jenkins séparément)
RUN mvn clean package -DskipTests -B

# =============================================================
# STAGE 2 — RUNTIME
# Image légère JRE (pas besoin de tout le JDK en production)
# =============================================================
FROM eclipse-temurin:17-jre-alpine

# Métadonnées de l'image
LABEL maintainer="Alaa RAMI <Alaa.RAMI@esprit.tn>"
LABEL description="Gestion des Projets - Spring Boot Backend"
LABEL version="1.0.0"

WORKDIR /app

# On crée un utilisateur non-root pour la sécurité
# (bonne pratique : ne pas faire tourner une appli en tant que root)
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

# On copie uniquement le JAR depuis le stage builder
COPY --from=builder /app/target/backend-1.0.0.jar app.jar

# On donne les droits à l'utilisateur applicatif
RUN chown appuser:appgroup app.jar

# On bascule sur l'utilisateur non-root
USER appuser

# Port exposé par l'application Spring Boot
EXPOSE 8089

# Point d'entrée : lance le JAR Spring Boot
# Les variables d'environnement DB_HOST, DB_USER, etc. seront
# injectées par Docker Compose au démarrage du conteneur
ENTRYPOINT ["java", "-jar", "app.jar"]
