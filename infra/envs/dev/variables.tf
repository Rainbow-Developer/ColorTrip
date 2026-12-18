variable "project_id" {
  description = "GCP 프로젝트 ID"
  type        = string
}

variable "region" {
  description = "기본 리전"
  type        = string
  default     = "asia-northeast3" # 서울
}

variable "zone" {
  description = "기본 영역(zone)"
  type        = string
  default     = "asia-northeast3-a"
}

variable "environment" {
  description = "환경 이름(dev | prod). 리소스 이름 접두사에 사용"
  type        = string
}

variable "subnet_cidr" {
  description = "서브넷 CIDR"
  type        = string
  default     = "10.10.0.0/24"
}

# --- 인스턴스 ---
variable "instance_machine_type" {
  description = "Compute Engine 머신 타입"
  type        = string
  default     = "e2-small"
}

variable "instance_disk_gb" {
  description = "부팅 디스크 크기(GB)"
  type        = number
  default     = 20
}
