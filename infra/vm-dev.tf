# ==================================
# Compute Cloud: VM "dev"
# ==================================

resource "yandex_compute_instance" "vm_dev" {
  name                      = var.vm_dev.name
  hostname                  = var.vm_dev.name
  platform_id               = var.vm_platform_id
  zone                      = var.zone
  allow_stopping_for_update = true

  # Новые версии образа в семействе не должны пересоздавать ВМ
  lifecycle {
    ignore_changes = [boot_disk[0].initialize_params[0].image_id]
  }

  labels = {
    env     = "dev"
    project = "sausage-store"
  }

  resources {
    cores         = var.vm_dev.cores
    memory        = var.vm_dev.memory
    core_fraction = var.vm_dev.core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.vm_dev.disk_size
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.infra_subnet.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.infra_sg.id]
  }

  metadata = {
    serial-port-enable = "0"
    ssh-keys           = "${var.ssh_user}:${var.ssh_public_key}"
  }
}

output "vm_dev_id" {
  value = yandex_compute_instance.vm_dev.id
}

output "vm_dev_name" {
  value = yandex_compute_instance.vm_dev.name
}

output "vm_dev_address" {
  description = "Публичный IP-адрес ВМ dev"
  value       = yandex_compute_instance.vm_dev.network_interface[0].nat_ip_address
}
