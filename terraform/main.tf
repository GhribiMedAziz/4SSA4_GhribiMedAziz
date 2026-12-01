# =============================================================
# Terraform IaC (Bonus PDF) — Provisionnement Docker
# Utilisation :
#   cd terraform
#   terraform init
#   terraform apply -auto-approve
# =============================================================
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "devops_network" {
  name = "devops-network"
}

resource "docker_volume" "mysql_data" {
  name = "tf_mysql_data"
}

resource "docker_image" "mysql" {
  name = "mysql:8.0"
}

resource "docker_container" "mysql" {
  name  = "tf-mysql-gestion-projets"
  image = docker_image.mysql.image_id
  env = [
    "MYSQL_ROOT_PASSWORD=root",
    "MYSQL_DATABASE=test_db"
  ]
  ports {
    internal = 3306
    external = 3306
  }
  volumes {
    volume_name    = docker_volume.mysql_data.name
    container_path = "/var/lib/mysql"
  }
  networks_advanced {
    name = docker_network.devops_network.name
    aliases = ["mysql"]
  }
}

resource "docker_image" "spring" {
  name = "ghribimedaziz_4ssa4_gestionprojets:latest"
  build {
    context    = "../backend"
    dockerfile = "Dockerfile"
  }
}

resource "docker_container" "spring" {
  name       = "tf-spring-gestion-projets"
  image      = docker_image.spring.image_id
  depends_on = [docker_container.mysql]
  env = [
    "DB_HOST=mysql",
    "DB_PORT=3306",
    "DB_NAME=test_db",
    "DB_USER=root",
    "DB_PASSWORD=root"
  ]
  ports {
    internal = 8089
    external = 8089
  }
  networks_advanced {
    name = docker_network.devops_network.name
    aliases = ["spring"]
  }
}

resource "docker_image" "angular" {
  name = "ghribimedaziz_4ssa4_gestionprojets_frontend:latest"
  build {
    context    = "../frontend"
    dockerfile = "Dockerfile"
  }
}

resource "docker_container" "angular" {
  name       = "tf-angular-gestion-projets"
  image      = docker_image.angular.image_id
  depends_on = [docker_container.spring]
  ports {
    internal = 80
    external = 4200
  }
  networks_advanced {
    name = docker_network.devops_network.name
    aliases = ["angular"]
  }
}
