output "ssh_command" {
  description = "Подключение к виртуальной машине"
  value       = "ssh -i ${local.ssh_key} yc-user@${yandex_compute_instance.bookstore.network_interface[0].nat_ip_address}"
}

output "app_url" {
  description = "Адрес приложения Jmix Bookstore"
  value       = "http://${yandex_compute_instance.bookstore.network_interface[0].nat_ip_address}:8080"
}
