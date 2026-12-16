# ---------- S3 backend ----------
output "s3_bucket_name" {
  description = "Назва S3-бакета для стейтів"
  value       = module.s3_backend.s3_bucket_name
}

output "dynamodb_table_name" {
  description = "Назва таблиці DynamoDB для блокування стейтів"
  value       = module.s3_backend.dynamodb_table_name
}

# ---------- VPC ----------
output "vpc_id" {
  description = "ID VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "ID публічних підмереж"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "ID приватних підмереж"
  value       = module.vpc.private_subnet_ids
}

# ---------- ECR ----------
output "ecr_repository_url" {
  description = "URL репозиторію ECR"
  value       = module.ecr.repository_url
}

# ---------- EKS ----------
output "eks_cluster_name" {
  description = "Назва кластера EKS"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "Endpoint Kubernetes API"
  value       = module.eks.cluster_endpoint
}

output "eks_node_group_name" {
  description = "Назва групи вузлів"
  value       = module.eks.node_group_name
}

output "kubeconfig_command" {
  description = "Команда для налаштування kubectl"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

# ---------- Jenkins ----------
output "jenkins_url" {
  description = "Адреса Jenkins"
  value       = module.jenkins.url
}

output "jenkins_admin_username" {
  description = "Логін адміністратора Jenkins"
  value       = module.jenkins.admin_username
}

output "jenkins_admin_password" {
  description = "Пароль адміністратора: terraform output -raw jenkins_admin_password"
  value       = module.jenkins.admin_password
  sensitive   = true
}

# ---------- Argo CD ----------
output "argocd_url" {
  description = "Адреса Argo CD"
  value       = module.argo_cd.url
}

output "argocd_admin_password" {
  description = "Початковий пароль користувача admin: terraform output -raw argocd_admin_password"
  value       = module.argo_cd.admin_password
  sensitive   = true
}

# ---------- Django ----------
output "django_app_url_command" {
  description = "Команда, що показує адресу Django-застосунку"
  value       = "kubectl get svc django-app -n ${module.argo_cd.app_namespace} -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
}
