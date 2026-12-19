# ==================================
# Input variables
# ==================================

# cloud_id и folder_id задаются CI/CD-переменными TF_VAR_cloud_id и TF_VAR_folder_id
variable "cloud_id" {
  description = "Yandex Cloud ID"
  type        = string
}

variable "folder_id" {
  description = "Yandex Cloud folder ID"
  type        = string
}

# Публичный SSH-ключ задаётся в terraform.tfvars
variable "ssh_public_key" {
  description = "Публичный SSH-ключ, который будет добавлен на ВМ"
  type        = string
}

variable "ssh_user" {
  description = "Пользователь для SSH-доступа к ВМ"
  type        = string
  default     = "ubuntu"
}

variable "zone" {
  description = "Зона доступности"
  type        = string
  default     = "ru-central1-a"
}

variable "network_name" {
  description = "Имя облачной сети"
  type        = string
}

variable "subnet_cidr" {
  description = "CIDR подсети в основной зоне (vm-dev)"
  type        = string
}

# vm-prod вынесена в отдельную зону: квота на объём network-hdd дисков считается по зонам
variable "prod_zone" {
  description = "Зона доступности для vm-prod"
  type        = string
  default     = "ru-central1-d"
}

variable "prod_subnet_cidr" {
  description = "CIDR подсети в зоне vm-prod"
  type        = string
}

variable "security_group_name" {
  description = "Имя группы безопасности для ВМ"
  type        = string
}

variable "allowed_ingress_ports" {
  description = "Порты, на которые разрешён входящий TCP-трафик"
  type        = list(number)
  default     = [22, 8200]
}

variable "image_family" {
  description = "Семейство образа ОС для ВМ"
  type        = string
  default     = "ubuntu-2204-lts"
}

variable "vm_platform_id" {
  description = "Платформа Compute Cloud"
  type        = string
  default     = "standard-v3"
}

variable "vm_dev" {
  description = "Параметры ВМ dev"
  type = object({
    name          = string
    cores         = number
    memory        = number
    core_fraction = number
    disk_size     = number
  })
}

variable "vm_prod" {
  description = "Параметры ВМ prod"
  type = object({
    name          = string
    cores         = number
    memory        = number
    core_fraction = number
    disk_size     = number
  })
}
