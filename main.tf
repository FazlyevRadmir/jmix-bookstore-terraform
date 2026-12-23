variable "folder_name" {
  description = "Имя каталога Yandex Cloud для названий ресурсов и SSH-ключа."
  type        = string
  default     = "default"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.folder_name))
    error_message = "Проверьте имя каталога в текущем профиле yc."
  }
}

variable "coi_image_id" {
  description = "ID образа, зафиксированный prepare.sh. Без него используется актуальный образ семейства COI."
  type        = string
  default     = null
}

locals {
  zone       = "ru-central1-d"
  vm_name    = "${var.folder_name}-docker-engine"
  ssh_key    = "~/.ssh/${local.vm_name}"
  public_key = trimspace(file(pathexpand("${local.ssh_key}.pub")))
  cloud_config = {
    users = [{
      name                = "yc-user"
      shell               = "/bin/bash"
      sudo                = "ALL=(ALL) NOPASSWD:ALL"
      ssh_authorized_keys = [local.public_key]
    }]
  }
}

# Конфигурация работает и без prepare.sh для каталога default.
data "yandex_compute_image" "coi" {
  count  = var.coi_image_id == null ? 1 : 0
  family = "container-optimized-image"
}

resource "yandex_vpc_network" "bookstore" {
  name = "${var.folder_name}-network"
}

resource "yandex_vpc_subnet" "bookstore" {
  name           = "${var.folder_name}-subnet"
  zone           = local.zone
  network_id     = yandex_vpc_network.bookstore.id
  v4_cidr_blocks = ["192.168.10.0/24"]
}

resource "yandex_compute_instance" "bookstore" {
  name        = local.vm_name
  hostname    = local.vm_name
  zone        = local.zone
  platform_id = "standard-v3"

  resources {
    cores         = 2
    core_fraction = 20
    memory        = 8
  }

  scheduling_policy {
    preemptible = true
  }

  boot_disk {
    auto_delete = true
    initialize_params {
      name     = "${local.vm_name}-boot-disk"
      type     = "network-ssd"
      size     = 25
      image_id = var.coi_image_id != null ? var.coi_image_id : data.yandex_compute_image.coi[0].id
    }
  }

  network_interface {
    subnet_id = yandex_vpc_subnet.bookstore.id
    nat       = true
  }

  metadata = {
    user-data      = "#cloud-config\n${yamlencode(local.cloud_config)}"
    docker-compose = file("${path.module}/docker-compose.yaml")
  }

  # Новая версия семейства COI не должна заменять существующую ВМ.
  lifecycle {
    ignore_changes = [boot_disk[0].initialize_params[0].image_id]
  }
}
