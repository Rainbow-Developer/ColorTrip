# ColorTrip 환경별 기반 리소스
# DB는 Cloud SQL 대신 인스턴스 안의 Postgres 컨테이너로 운영한다(dev 비용 절감).

locals {
  # 리소스 이름 접두사: 단일 프로젝트에 dev/prod가 공존할 수 있어 환경명을 포함한다.
  name_prefix = "colortrip-${var.environment}"

  # 활성화할 GCP API
  gcp_services = [
    "compute.googleapis.com",          # Compute Engine(인스턴스·VPC·방화벽)
    "artifactregistry.googleapis.com", # Docker 이미지 저장소
    "secretmanager.googleapis.com",    # 시크릿 저장
    "iam.googleapis.com",              # 서비스 계정·권한
    "iamcredentials.googleapis.com",   # 키리스 인증(GitHub Actions WIF)
    "iap.googleapis.com",              # IAP 터널(CI 배포 SSH)
  ]

  # 앱 인스턴스 서비스 계정 권한
  app_sa_roles = [
    "roles/artifactregistry.reader",      # 이미지 pull
    "roles/secretmanager.secretAccessor", # 시크릿 읽기
    "roles/logging.logWriter",            # 로그 기록
    "roles/monitoring.metricWriter",      # 메트릭 기록
  ]
}

# --- 필요한 GCP API 활성화 ---
resource "google_project_service" "services" {
  for_each           = toset(local.gcp_services)
  project            = var.project_id
  service            = each.value
  disable_on_destroy = false # destroy 시 API를 끄지 않음(다른 리소스 영향 방지)
}

# --- 네트워크(VPC·서브넷·방화벽) ---
module "network" {
  source       = "../../modules/network"
  network_name = local.name_prefix
  region       = var.region
  subnet_cidr  = var.subnet_cidr

  depends_on = [google_project_service.services]
}

# --- 인스턴스용 서비스 계정 ---
resource "google_service_account" "app" {
  account_id   = "${local.name_prefix}-app"
  display_name = "ColorTrip 앱 인스턴스 서비스 계정 (${var.environment})"
}

resource "google_project_iam_member" "app" {
  for_each = toset(local.app_sa_roles)
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.app.email}"
}

# --- Artifact Registry(Docker 이미지 저장소) ---
resource "google_artifact_registry_repository" "docker" {
  location      = var.region
  repository_id = local.name_prefix
  format        = "DOCKER"
  description   = "ColorTrip 컨테이너 이미지 (${var.environment})"

  depends_on = [google_project_service.services]
}

# --- Compute Engine 인스턴스(FE+BE Docker 호스트) ---
module "compute" {
  source                = "../../modules/compute"
  name                  = "${local.name_prefix}-app"
  region                = var.region
  zone                  = var.zone
  machine_type          = var.instance_machine_type
  disk_gb               = var.instance_disk_gb
  subnetwork            = module.network.subnet_id
  service_account_email = google_service_account.app.email
  tags                  = ["ssh", "web"]

  depends_on = [google_project_service.services]
}

# --- DB 비밀번호(Secret Manager) ---
# Postgres는 인스턴스의 Docker 컨테이너로 뜬다(deploy/docker-compose.yml). 비밀번호만 여기서
# 만들어 두고, deploy.sh가 인스턴스 서비스 계정으로 읽어 컨테이너와 API에 함께 주입한다.
resource "random_password" "db" {
  length  = 24
  special = false # 연결 문자열 인코딩 이슈 방지(영숫자만)
}

resource "google_secret_manager_secret" "db_password" {
  secret_id = "${local.name_prefix}-db-password"

  replication {
    auto {}
  }

  depends_on = [google_project_service.services]
}

resource "google_secret_manager_secret_version" "db_password" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = random_password.db.result
}
