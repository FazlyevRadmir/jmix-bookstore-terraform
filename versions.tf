terraform {
  required_version = ">= 1.5.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "= 0.180.0"
    }
  }
}

# Провайдер получает YC_TOKEN, YC_CLOUD_ID и YC_FOLDER_ID из окружения.
provider "yandex" {}
