output "url" {
  description = "Адреса Jenkins"
  value       = try("http://${data.kubernetes_service_v1.jenkins.status[0].load_balancer[0].ingress[0].hostname}", null)
}

output "namespace" {
  description = "Namespace Jenkins"
  value       = helm_release.jenkins.namespace
}

output "admin_username" {
  description = "Логін адміністратора"
  value       = "admin"
}

output "admin_password" {
  description = "Пароль адміністратора"
  value       = try(data.kubernetes_secret_v1.jenkins.data["jenkins-admin-password"], null)
  sensitive   = true
}

output "agent_role_arn" {
  description = "ARN IAM-ролі, з якою Kaniko пушить в ECR"
  value       = aws_iam_role.agent.arn
}
