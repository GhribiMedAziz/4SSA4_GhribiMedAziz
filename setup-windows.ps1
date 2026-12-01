# =============================================================
# Déploiement Chaîne DevOps sous Windows (Docker Desktop)
# Projet : 4SSA4_GhribiMedAziz
# Exécution : .\setup-windows.ps1
# =============================================================

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host " Déploiement Chaîne DevOps (Windows) — 4SSA4_GhribiMedAziz" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan

# 1. Vérifier que Docker Desktop est installé et démarré
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "[ERREUR] Docker Desktop n'est pas installé ou pas dans le PATH." -ForegroundColor Red
    Write-Host "Téléchargez Docker Desktop : https://www.docker.com/products/docker-desktop/" -ForegroundColor Yellow
    Write-Host "Ou via PowerShell : winget install -e --id Docker.DockerDesktop" -ForegroundColor Yellow
    exit 1
}

docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERREUR] Docker Desktop n'est pas démarré." -ForegroundColor Red
    Write-Host "Ouvrez Docker Desktop, attendez 'Engine running', puis relancez .\setup-windows.ps1" -ForegroundColor Yellow
    exit 1
}

Write-Host "`n[1/5] Téléchargement séquentiel des images Docker (évite l'expiration du token sur connexion lente)..." -ForegroundColor Green
$images = @("mysql:8.0", "prom/prometheus:v2.52.0", "grafana/grafana:11.0.0", "sonarqube:10.6-community")
foreach ($img in $images) {
    Write-Host "  -> docker pull $img" -ForegroundColor Gray
    docker pull $img
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

Write-Host "`n[2/5] Construction et démarrage des services (MySQL, Spring, Angular, SonarQube, Prometheus, Grafana)..." -ForegroundColor Green
docker compose up -d --build
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "`n[3/5] Construction et démarrage du serveur Jenkins (avec Docker CLI intégré)..." -ForegroundColor Green
docker compose -f docker-compose.jenkins.yml up -d --build
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "`n[4/5] État des conteneurs :" -ForegroundColor Green
docker compose ps
docker compose -f docker-compose.jenkins.yml ps

Write-Host "`n[5/5] URLs d'accès :" -ForegroundColor Cyan
Write-Host "  - Frontend Angular : http://localhost:4200"
Write-Host "  - Backend Spring   : http://localhost:8089/entreprise/all"
Write-Host "  - Actuator Metrics : http://localhost:8089/actuator/prometheus"
Write-Host "  - SonarQube        : http://localhost:9000  (admin / admin)"
Write-Host "  - Prometheus       : http://localhost:9090/targets"
Write-Host "  - Grafana          : http://localhost:3000  (admin / admin)"
Write-Host "  - Jenkins          : http://localhost:8081"

Write-Host "`nMot de passe initial Jenkins (si premier démarrage) :" -ForegroundColor Yellow
docker exec jenkins-devops cat /var/jenkins_home/secrets/initialAdminPassword 2>$null
