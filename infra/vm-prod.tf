# ==================================
# Compute Cloud: VM "prod"
# ==================================

resource "yandex_compute_instance" "vm_prod" {
  name                      = var.vm_prod.name
  hostname                  = var.vm_prod.name
  platform_id               = var.vm_platform_id
  zone                      = var.prod_zone
  allow_stopping_for_update = true

  # Новые версии образа в семействе не должны пересоздавать ВМ
  lifecycle {
    ignore_changes = [boot_disk[0].initialize_params[0].image_id]
  }

  labels = {
    env     = "prod"
    project = "sausage-store"
  }

  resources {
    cores         = var.vm_prod.cores
    memory        = var.vm_prod.memory
    core_fraction = var.vm_prod.core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.vm_prod.disk_size
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.prod_subnet.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.infra_sg.id]
  }

  metadata = {
    serial-port-enable = "0"
    ssh-keys           = "${var.ssh_user}:${var.ssh_public_key}"
  }
}

output "vm_prod_id" {
  value = yandex_compute_instance.vm_prod.id
}

output "vm_prod_name" {
  value = yandex_compute_instance.vm_prod.name
}

output "vm_prod_address" {
  description = "Публичный IP-адрес ВМ prod"
  value       = yandex_compute_instance.vm_prod.network_interface[0].nat_ip_address
}
