#!/usr/bin/env bash
set -euo pipefail

echo "============================================================"
echo " DÃ©ploiement ChaÃ®ne DevOps â€” 4SSA4_GhribiMedAziz"
echo "============================================================"

# VÃ©rification Docker
if ! command -v docker >/dev/null 2>&1; then
  echo "[ERREUR] Docker n'est pas installÃ© sur cette machine Ubuntu."
  echo "Installez Docker : curl -fsSL https://get.docker.com | sh && sudo usermod -aG docker \$USER"
  exit 1
fi

COMPOSE_CMD="docker compose"
if ! docker compose version >/dev/null 2>&1; then
  COMPOSE_CMD="docker-compose"
fi

echo "[1/4] Construction et dÃ©marrage des services applicatifs + monitoring + SonarQube..."
$COMPOSE_CMD up -d --build

echo "[2/4] DÃ©marrage du serveur Jenkins (avec Docker CLI intÃ©grÃ©)..."
$COMPOSE_CMD -f docker-compose.jenkins.yml up -d --build

echo "[3/4] Ã‰tat des conteneurs :"
$COMPOSE_CMD ps
$COMPOSE_CMD -f docker-compose.jenkins.yml ps

echo "[4/4] URLs d'accÃ¨s :"
echo "  - Frontend Angular : http://localhost:4200"
echo "  - Backend Spring   : http://localhost:8089/entreprise/all"
echo "  - Actuator Metrics : http://localhost:8089/actuator/prometheus"
echo "  - SonarQube        : http://localhost:9000  (admin/admin)"
echo "  - Prometheus       : http://localhost:9090/targets"
echo "  - Grafana          : http://localhost:3000  (admin/admin)"
echo "  - Jenkins          : http://localhost:8081"
echo ""
echo "Mot de passe initial Jenkins :"
echo "  docker exec jenkins-devops cat /var/jenkins_home/secrets/initialAdminPassword"
