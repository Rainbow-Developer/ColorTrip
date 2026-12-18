# Compute Engine 인스턴스 + 고정 외부 IP
# FE·BE 컨테이너를 Docker로 구동하는 단일 호스트.

# 고정 외부 IP (도메인 연결 대비, 실행 중 인스턴스에 붙어 있으면 무료)
resource "google_compute_address" "ext" {
  name   = "${var.name}-ip"
  region = var.region
}

resource "google_compute_instance" "vm" {
  name         = var.name
  zone         = var.zone
  machine_type = var.machine_type
  tags         = var.tags

  boot_disk {
    initialize_params {
      image = var.image
      size  = var.disk_gb
      type  = "pd-balanced"
    }
  }

  network_interface {
    subnetwork = var.subnetwork

    # 공인 IP(고정) 부착
    access_config {
      nat_ip = google_compute_address.ext.address
    }
  }

  # 인스턴스에 부착할 서비스 계정 (레지스트리 pull·Secret 접근)
  service_account {
    email  = var.service_account_email
    scopes = ["cloud-platform"]
  }

  # OS Login 활성화 — CI 배포자 SA가 IAP SSH로 접속(키 없이 IAM 제어)
  metadata = {
    enable-oslogin = "TRUE"
  }

  # 부팅 시 Docker·compose 설치
  metadata_startup_script = file("${path.module}/startup.sh")

  # 머신 타입·디스크 변경 시 인스턴스를 멈췄다 다시 띄울 수 있게 허용
  allow_stopping_for_update = true
}

# 부팅 디스크 일일 스냅샷 — DB(Postgres 컨테이너)와 인증 사진 볼륨이 이 디스크에 있다.
# Cloud SQL 자동 백업을 대신한다. 실행 중 스냅샷이라 crash-consistent이며,
# Postgres는 복원 시 WAL로 복구한다.
resource "google_compute_resource_policy" "daily_snapshot" {
  name   = "${var.name}-daily-snapshot"
  region = var.region

  snapshot_schedule_policy {
    schedule {
      daily_schedule {
        days_in_cycle = 1
        start_time    = "18:00" # UTC(=03:00 KST)
      }
    }

    retention_policy {
      max_retention_days    = var.snapshot_retention_days
      on_source_disk_delete = "KEEP_AUTO_SNAPSHOTS"
    }

    snapshot_properties {
      storage_locations = [var.region] # 서울 리전에만 보관(개인정보처리방침의 저장 위치와 일치)
    }
  }
}

resource "google_compute_disk_resource_policy_attachment" "boot_daily_snapshot" {
  name = google_compute_resource_policy.daily_snapshot.name
  disk = google_compute_instance.vm.name # 부팅 디스크 이름 = 인스턴스 이름
  zone = var.zone
}
