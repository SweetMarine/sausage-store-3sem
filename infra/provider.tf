# ==================================
# Terraform & Provider Configuration
# ==================================

terraform {
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = ">= 0.120"
    }
  }
  required_version = ">= 1.5"

  # State хранится во встроенном модуле GitLab Terraform states.
  # address / lock_address / unlock_address передаются через переменные окружения
  # TF_HTTP_ADDRESS, TF_HTTP_LOCK_ADDRESS, TF_HTTP_UNLOCK_ADDRESS (см. .gitlab-ci.yml) и имеют вид:
  #   https://cloud-services-engineer.gitlab.students-projects.ru/api/v4/projects/<project id>/terraform/state/tfstate
  #   https://cloud-services-engineer.gitlab.students-projects.ru/api/v4/projects/<project id>/terraform/state/tfstate/lock
  # Пароль (Access Token со scope api, read_api) — в CI/CD-переменной TF_HTTP_PASSWORD.
  backend "http" {
    lock_method    = "POST"
    unlock_method  = "DELETE"
    retry_wait_min = 5
    username       = "terraform"
  }
}

provider "yandex" {
  service_account_key_file = "authorized_key.json"
  cloud_id                 = var.cloud_id
  folder_id                = var.folder_id
  zone                     = var.zone
}

output "folder_id" {
  description = "ID каталога, в котором развёрнута инфраструктура"
  value       = var.folder_id
}
