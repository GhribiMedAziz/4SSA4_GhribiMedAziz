# Guide d'Exécution & Déploiement DevOps — Projet ESPRIT (2025-2026)

- **Étudiant** : Mohamed Aziz GHRIBI  
- **Classe** : `4SSA4`  
- **Compte GitHub** : `GhribiMedAziz`  
- **Nom du dépôt Git (format `classe_nomEtudiant`)** : `4SSA4_GhribiMedAziz` *(ou `4SSA4-GhribiMedAziz`)*  
- **Nom de l'image Docker Backend (format `nomprenom_classe_nomProjet`)** : `ghribimedaziz_4ssa4_gestionprojets`  
- **Nom de l'image Docker Frontend** : `ghribimedaziz_4ssa4_gestionprojets_frontend`

---

## Étape 1 — Corrections déjà appliquées au projet
1. Suppression du dossier dupliqué `backend/backend/`.
2. Ajout de `H2` en scope `test` dans `backend/pom.xml` + `backend/src/test/resources/application.properties` pour exécuter `mvn test` / `mvn package` sans dépendre d'un serveur MySQL actif.
3. Configuration des services Angular (`frontend/src/app/services/*.ts`) sur `/api/...` + `frontend/proxy.conf.json` pour fonctionner à la fois en local (`ng serve` → port `8089`) et sous Docker Nginx (`http://spring:8089/`).
4. Mise à jour de `frontend/Dockerfile` (`node:22-alpine`) et ajout des fichiers `.dockerignore`.
5. Ajout de `uid: prometheus` dans `monitoring/grafana/provisioning/datasources/prometheus.yml` pour que les graphiques du dashboard Grafana trouvent automatiquement la datasource.
6. Mise à jour des noms d'images et du pipeline dans `docker-compose.yml` et `Jenkinsfile`.

---

## Étape 2 — Commandes Maven (CLI)
Depuis `backend/` :

```bash
# Sous Windows (PowerShell)
.\mvnw.cmd clean compile test package install -B

# Sous Linux / Ubuntu VM
chmod +x mvnw
./mvnw clean compile test package install -B
```

Artefact généré : `backend/target/backend-1.0.0.jar`  
Rapports JUnit : `backend/target/surefire-reports/`

---

## Étape 3 — Git & GitHub (`4SSA4_GhribiMedAziz`)
1. Créer un nouveau dépôt vide sur GitHub (`https://github.com/new`) nommé **`4SSA4_GhribiMedAziz`** (sans README/gitignore car ils existent déjà).
2. Lier le dépôt local et pousser la branche :

```bash
git remote add origin https://github.com/GhribiMedAziz/4SSA4_GhribiMedAziz.git
git branch -M main
git push -u origin main
```

---

## Étape 4 — Conteneurisation Docker & Docker Compose
Depuis la racine du projet :

```powershell
# Option rapide sous Windows PowerShell (avec Docker Desktop démarré) :
.\setup-windows.ps1
```

```bash
# Option rapide sous Ubuntu :
chmod +x setup-ubuntu.sh
./setup-ubuntu.sh

# Ou manuellement :
docker compose up -d --build
docker compose -f docker-compose.jenkins.yml up -d --build

# Vérifier l'état des conteneurs
docker compose ps
```

Services exposés :
- **Frontend Angular (Nginx)** : `http://localhost:4200`
- **Backend Spring Boot** : `http://localhost:8089` (ex. `http://localhost:8089/entreprise/all`)
- **MySQL 8** : `localhost:3306` (base `test_db`, user `root` / pass `root`)
- **SonarQube** : `http://localhost:9000` (`admin` / `admin`)
- **Prometheus** : `http://localhost:9090`
- **Grafana** : `http://localhost:3000` (`admin` / `admin`)

---

## Étape 5 — Analyse de qualité SonarQube
1. Ouvrir `http://localhost:9000` (`admin` / `admin`, puis définir un nouveau mot de passe).
2. Aller dans **Administration → Security → Users → Tokens** et générer un token (ex. `sonarqube-token`).
3. Lancer l'analyse depuis `backend/` :

```bash
# Sous Linux / Ubuntu
./mvnw sonar:sonar -Dsonar.host.url=http://localhost:9000 -Dsonar.projectKey=gestion-projets -Dsonar.token=<VOTRE_TOKEN>

# Sous Windows PowerShell
.\mvnw.cmd sonar:sonar -Dsonar.host.url=http://localhost:9000 -Dsonar.projectKey=gestion-projets -Dsonar.token=<VOTRE_TOKEN>
```

---

## Étape 6 — Automatisation Jenkins (CI/CD)
1. **Plugins requis dans Jenkins** (*Manage Jenkins → Plugins*) :
   - `Pipeline`
   - `Git`
   - `SonarQube Scanner`
   - `Docker Pipeline`
2. **Credentials** (*Manage Jenkins → Credentials → System → Global*) :
   - `dockerhub-credentials` : type **Username with password** (votre compte DockerHub).
   - `sonarqube-token` : type **Secret text** (le token généré à l'étape 5).
3. **Configuration SonarQube dans Jenkins** (*Manage Jenkins → System → SonarQube servers*) :
   - Name : `SonarQube-Server`
   - Server URL : `http://localhost:9000` *(ou `http://sonarqube:9000` si Jenkins est sur le réseau Docker `devops-network`)*
   - Server authentication token : sélectionner `sonarqube-token`.
   - Dans SonarQube (*Administration → Configuration → Webhooks*), ajouter le webhook Jenkins : `http://<IP_JENKINS>:8080/sonarqube-webhook/`.
4. **Créer le Job Pipeline** :
   - *New Item* → Nom : `4SSA4_GhribiMedAziz_Pipeline` → Type : **Pipeline**.
   - Section **Pipeline** → Definition : *Pipeline script from SCM* → SCM : *Git* → URL : `https://github.com/GhribiMedAziz/4SSA4_GhribiMedAziz.git` → Branch : `*/main` → Script Path : `Jenkinsfile`.
5. **Améliorations possibles (page 2 du PDF)** :
   - **Webhook GitHub + Ngrok** : `ngrok http 8080` puis configurer le webhook GitHub vers `https://<id>.ngrok-free.app/github-webhook/` et activer *GitHub hook trigger for GITScm polling* dans le job Jenkins.
   - **Notifications Email** : configurer SMTP dans *Manage Jenkins → System → E-mail Notification* et décommenter les blocs `mail` dans `Jenkinsfile`.

---

## Étape 7 — Continuous Monitoring (Prometheus + Grafana)
1. Vérifier que le backend expose les métriques : `http://localhost:8089/actuator/prometheus`.
2. Vérifier que Prometheus scrape le backend : ouvrir `http://localhost:9090/targets` → le job `spring-boot-backend` doit être **UP**.
3. Ouvrir Grafana sur `http://localhost:3000` (`admin` / `admin`) → **Dashboards → DevOps ESPRIT → Spring Boot Application Monitoring**.
   - La datasource `Prometheus` et le dashboard sont provisionnés automatiquement au démarrage.

---

## Bonus Architecture (Page 1 & 2 du PDF)
- **Jenkins prêt avec Docker** : `jenkins/Dockerfile` + `docker-compose.jenkins.yml` (port `8081`).
- **Kubernetes** : manifestes complets (MySQL, Spring, Angular, Prometheus + Grafana) dans `k8s/deployment-all.yaml` :
  ```bash
  kubectl apply -f k8s/deployment-all.yaml
  kubectl get pods -n gestion-projets
  ```
- **Terraform (IaC)** : configuration Docker dans `terraform/main.tf` :
  ```bash
  cd terraform && terraform init && terraform apply -auto-approve
  ```
