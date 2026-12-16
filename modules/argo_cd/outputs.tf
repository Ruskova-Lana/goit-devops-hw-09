output "hostname" {
  description = "Hostname LoadBalancer сервера Argo CD"
  value       = try(data.kubernetes_service_v1.argocd_server.status[0].load_balancer[0].ingress[0].hostname, null)
}

output "url" {
  description = "Адреса Argo CD (самопідписаний сертифікат)"
  value       = try("https://${data.kubernetes_service_v1.argocd_server.status[0].load_balancer[0].ingress[0].hostname}", null)
}

output "admin_password" {
  description = "Початковий пароль користувача admin"
  value       = try(data.kubernetes_secret_v1.initial_admin.data["password"], null)
  sensitive   = true
}

output "namespace" {
  description = "Namespace Argo CD"
  value       = helm_release.argo_cd.namespace
}

output "app_namespace" {
  description = "Namespace застосунку"
  value       = kubernetes_namespace_v1.app.metadata[0].name
}
