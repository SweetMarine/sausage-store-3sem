# ==================================
# Network: VPC, subnet, security group
# ==================================

resource "yandex_vpc_network" "infra_network" {
  name = var.network_name

  labels = {
    project = "sausage-store"
  }
}

resource "yandex_vpc_subnet" "infra_subnet" {
  name           = "${var.network_name}-${var.zone}"
  zone           = var.zone
  network_id     = yandex_vpc_network.infra_network.id
  v4_cidr_blocks = [var.subnet_cidr]
}

resource "yandex_vpc_subnet" "prod_subnet" {
  name           = "${var.network_name}-${var.prod_zone}"
  zone           = var.prod_zone
  network_id     = yandex_vpc_network.infra_network.id
  v4_cidr_blocks = [var.prod_subnet_cidr]
}

# Входящий трафик разрешён только на 22 (SSH) и 8200 (HTTP, Vault), исходящий — весь.
resource "yandex_vpc_security_group" "infra_sg" {
  name        = var.security_group_name
  description = "Allow inbound SSH (22) and HTTP (8200), allow all outbound"
  network_id  = yandex_vpc_network.infra_network.id

  dynamic "ingress" {
    for_each = var.allowed_ingress_ports
    content {
      protocol       = "TCP"
      description    = "Allow inbound TCP ${ingress.value}"
      v4_cidr_blocks = ["0.0.0.0/0"]
      port           = ingress.value
    }
  }

  egress {
    protocol       = "ANY"
    description    = "Allow all outbound traffic"
    v4_cidr_blocks = ["0.0.0.0/0"]
    from_port      = 0
    to_port        = 65535
  }

  labels = {
    project = "sausage-store"
  }
}

data "yandex_compute_image" "ubuntu" {
  family = var.image_family
}

output "network_id" {
  value = yandex_vpc_network.infra_network.id
}

output "security_group_id" {
  value = yandex_vpc_security_group.infra_sg.id
}

output "security_group_name" {
  value = yandex_vpc_security_group.infra_sg.name
}
