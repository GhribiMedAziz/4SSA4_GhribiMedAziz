// =============================================================
// Jenkinsfile — Pipeline CI/CD Gestion des Projets
// Projet DevOps ESPRIT 2025-2026
//
// Prérequis Jenkins :
//   - Plugin : Pipeline, Git, SonarQube Scanner, Docker Pipeline
//   - Credentials configurés :
//       * "dockerhub-credentials" → user/password DockerHub
//       * "sonarqube-token"       → token SonarQube (secret text)
//   - SonarQube Server configuré dans Jenkins > Configure System
//     sous le nom "SonarQube-Server"
// =============================================================

pipeline {

    // Exécution sur n'importe quel agent Jenkins disponible
    agent any

    // Variables globales du pipeline
    environment {
        // --- Docker ---
        // Format demandé : nomprenom_classe_nomProjet
        DOCKER_IMAGE_BACKEND  = "ghribimedaziz_4ssa4_gestionprojets"
        DOCKER_IMAGE_FRONTEND = "ghribimedaziz_4ssa4_gestionprojets_frontend"
        DOCKER_TAG            = "${BUILD_NUMBER}"   // Tag = numéro du build Jenkins

        // --- SonarQube ---
        SONAR_PROJECT_KEY = "gestion-projets"

        // --- Répertoire du backend ---
        BACKEND_DIR = "backend"
    }

    // Déclencheurs : rebuild automatique toutes les heures
    // ou via webhook GitHub (configuré séparément)
    triggers {
        pollSCM('H * * * *')   // Vérifie le repo Git toutes les heures
    }

    stages {

        // ---------------------------------------------------------
        // ÉTAPE 1 : Récupération du code source depuis Git
        // Jenkins clone/pull le repo GitHub automatiquement
        // ---------------------------------------------------------
        stage('1 — Checkout') {
            steps {
                echo '📥 Récupération du code depuis GitHub...'
                checkout scm   // scm = configuration Git du job Jenkins
                echo "✅ Code récupéré. Branch: ${env.GIT_BRANCH}, Commit: ${env.GIT_COMMIT?.take(8)}"
            }
        }

        // ---------------------------------------------------------
        // ÉTAPE 2 : Commandes Maven
        // clean   → supprime le dossier target/ (build précédent)
        // compile → compile le code Java
        // test    → lance les tests JUnit
        // package → crée le JAR exécutable dans target/
        // ---------------------------------------------------------
        stage('2 — Maven Build') {
            steps {
                echo '🔨 Build Maven : clean → compile → test → package...'
                dir("${BACKEND_DIR}") {
                    sh '''
                        chmod +x mvnw
                        ./mvnw clean test package -B
                    '''
                    echo '✅ JAR produit dans target/'
                }
            }
            post {
                // Publie les résultats des tests JUnit dans Jenkins
                always {
                    junit allowEmptyResults: true,
                          testResults: "${BACKEND_DIR}/target/surefire-reports/*.xml"
                }
            }
        }

        // ---------------------------------------------------------
        // ÉTAPE 3 : Analyse qualité avec SonarQube
        // SonarQube analyse le code et remonte :
        //   - Bugs, Vulnerabilities, Code Smells
        //   - Couverture des tests (si Jacoco configuré)
        //   - Duplications de code
        // Résultats visibles sur http://localhost:9000
        // ---------------------------------------------------------
        stage('3 — SonarQube Analysis') {
            steps {
                echo '🔍 Analyse SonarQube en cours...'
                dir("${BACKEND_DIR}") {
                    // withSonarQubeEnv injecte automatiquement l'URL et le token
                    // configurés dans Jenkins > Configure System > SonarQube
                    withSonarQubeEnv('SonarQube-Server') {
                        sh '''
                            chmod +x mvnw
                            ./mvnw sonar:sonar -B \
                                -Dsonar.projectKey=${SONAR_PROJECT_KEY} \
                                -Dsonar.projectName="Gestion des Projets" \
                                -Dsonar.java.binaries=target/classes
                        '''
                    }
                }
                echo '✅ Analyse SonarQube terminée. Voir http://localhost:9000'
            }
        }

        // ---------------------------------------------------------
        // ÉTAPE 4 : Quality Gate SonarQube
        // Jenkins attend le résultat de l'analyse SonarQube.
        // Si le Quality Gate échoue (trop de bugs/vulnérabilités),
        // le pipeline s'arrête ici et le déploiement est bloqué.
        // ---------------------------------------------------------
        stage('4 — Quality Gate') {
            steps {
                echo '⏳ Attente du Quality Gate SonarQube...'
                timeout(time: 5, unit: 'MINUTES') {
                    // abortPipeline: true → arrête si Quality Gate = FAILED
                    waitForQualityGate abortPipeline: true
                }
                echo '✅ Quality Gate passé !'
            }
        }

        // ---------------------------------------------------------
        // ÉTAPE 5 : Build des images Docker
        // On construit les deux images : backend Spring Boot et
        // frontend Angular. On les tague avec le numéro de build
        // ET avec "latest" pour faciliter le déploiement.
        // ---------------------------------------------------------
        stage('5 — Docker Build') {
            steps {
                echo '🐳 Construction des images Docker...'

                // --- Backend ---
                dir("${BACKEND_DIR}") {
                    script {
                        dockerImageBackend = docker.build(
                            "${DOCKER_IMAGE_BACKEND}:${DOCKER_TAG}",
                            "--file Dockerfile ."
                        )
                        // On tague aussi en "latest"
                        sh "docker tag ${DOCKER_IMAGE_BACKEND}:${DOCKER_TAG} ${DOCKER_IMAGE_BACKEND}:latest"
                    }
                }

                // --- Frontend ---
                dir("frontend") {
                    script {
                        dockerImageFrontend = docker.build(
                            "${DOCKER_IMAGE_FRONTEND}:${DOCKER_TAG}",
                            "--file Dockerfile ."
                        )
                        sh "docker tag ${DOCKER_IMAGE_FRONTEND}:${DOCKER_TAG} ${DOCKER_IMAGE_FRONTEND}:latest"
                    }
                }

                echo '✅ Images Docker construites avec succès'
            }
        }

        // ---------------------------------------------------------
        // ÉTAPE 6 : Push sur DockerHub
        // On pousse les images sur DockerHub pour les rendre
        // disponibles partout (livraison continue).
        // Les credentials "dockerhub-credentials" sont configurés
        // dans Jenkins > Credentials.
        // ---------------------------------------------------------
        stage('6 — Docker Push') {
            steps {
                echo '📤 Push des images sur DockerHub...'
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-credentials',
                    usernameVariable: 'DOCKERHUB_USER',
                    passwordVariable: 'DOCKERHUB_PASS'
                )]) {
                    sh '''
                        echo "$DOCKERHUB_PASS" | docker login -u "$DOCKERHUB_USER" --password-stdin

                        docker tag "${DOCKER_IMAGE_BACKEND}:${DOCKER_TAG}" "${DOCKERHUB_USER}/${DOCKER_IMAGE_BACKEND}:${DOCKER_TAG}"
                        docker tag "${DOCKER_IMAGE_BACKEND}:latest" "${DOCKERHUB_USER}/${DOCKER_IMAGE_BACKEND}:latest"
                        docker push "${DOCKERHUB_USER}/${DOCKER_IMAGE_BACKEND}:${DOCKER_TAG}"
                        docker push "${DOCKERHUB_USER}/${DOCKER_IMAGE_BACKEND}:latest"

                        docker tag "${DOCKER_IMAGE_FRONTEND}:${DOCKER_TAG}" "${DOCKERHUB_USER}/${DOCKER_IMAGE_FRONTEND}:${DOCKER_TAG}"
                        docker tag "${DOCKER_IMAGE_FRONTEND}:latest" "${DOCKERHUB_USER}/${DOCKER_IMAGE_FRONTEND}:latest"
                        docker push "${DOCKERHUB_USER}/${DOCKER_IMAGE_FRONTEND}:${DOCKER_TAG}"
                        docker push "${DOCKERHUB_USER}/${DOCKER_IMAGE_FRONTEND}:latest"

                        docker logout
                    '''
                }
                echo '✅ Images poussées sur DockerHub'
            }
        }

        // ---------------------------------------------------------
        // ÉTAPE 7 : Déploiement avec Docker Compose
        // On arrête les anciens conteneurs et on relance tout
        // avec les nouvelles images.
        // ---------------------------------------------------------
        stage('7 — Deploy (Docker Compose)') {
            steps {
                echo '🚀 Déploiement avec Docker Compose...'
                sh '''
                    COMPOSE_CMD="docker compose"
                    if ! docker compose version >/dev/null 2>&1; then
                        COMPOSE_CMD="docker-compose"
                    fi

                    $COMPOSE_CMD down --remove-orphans || true
                    $COMPOSE_CMD up -d --build
                    $COMPOSE_CMD ps
                '''
                echo '✅ Application déployée !'
                echo '🌐 Backend  : http://localhost:8089'
                echo '🌐 Frontend : http://localhost:4200'
                echo '📊 Grafana  : http://localhost:3000'
                echo '🔍 Sonar    : http://localhost:9000'
            }
        }

    }

    // ---------------------------------------------------------
    // ACTIONS POST-PIPELINE
    // S'exécutent toujours, peu importe le résultat
    // ---------------------------------------------------------
    post {
        success {
            echo '🎉 Pipeline terminé avec succès !'
            // Optionnel : envoyer un email de succès
            // mail to: 'ton.email@esprit.tn',
            //      subject: "✅ Build #${BUILD_NUMBER} réussi",
            //      body: "Le pipeline s'est terminé avec succès.\n${BUILD_URL}"
        }
        failure {
            echo '❌ Pipeline échoué ! Vérifier les logs.'
            // Optionnel : envoyer un email d'échec
            // mail to: 'ton.email@esprit.tn',
            //      subject: "❌ Build #${BUILD_NUMBER} échoué",
            //      body: "Le pipeline a échoué.\nVoir les logs : ${BUILD_URL}"
        }
        always {
            // Nettoyage : supprime les images non taguées pour libérer de l'espace
            sh 'docker image prune -f || true'
        }
    }
}
