# Несекретные параметры инфраструктуры.
# cloud_id и folder_id передаются из CI/CD-переменных TF_VAR_cloud_id / TF_VAR_folder_id.

# Публичный ключ (~/.ssh/semm_proj.pub); приватный — в CI/CD-переменной SSH_PRIVATE_KEY
ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOI1YsPXoehq4W74tyYTK7FbDWpW2FwQaqzHGiAEoNUG sem_proj"

zone                = "ru-central1-a"
network_name        = "sausage-store-network"
subnet_cidr         = "10.10.0.0/24"
prod_zone           = "ru-central1-b"
prod_subnet_cidr    = "10.10.1.0/24"
security_group_name = "sausage-store-sg"
image_family        = "ubuntu-2204-lts"

vm_dev = {
  name          = "vm-dev"
  cores         = 2
  memory        = 2
  core_fraction = 20
  disk_size     = 15
}

vm_prod = {
  name          = "vm-prod"
  cores         = 2
  memory        = 2
  core_fraction = 20
  disk_size     = 15
}
