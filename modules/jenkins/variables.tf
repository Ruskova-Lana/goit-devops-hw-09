# ---------- Helm ----------
variable "namespace" {
  description = "Namespace для Jenkins і його агентів"
  type        = string
  default     = "jenkins"
}

variable "chart_version" {
  description = "Версія Helm-чарта jenkins/jenkins"
  type        = string
  default     = "5.15.12"
}

variable "storage_size" {
  description = "Розмір EBS-диска для JENKINS_HOME"
  type        = string
  default     = "10Gi"
}

variable "allowed_cidrs" {
  description = "CIDR-блоки, з яких доступний веб-інтерфейс"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

# ---------- AWS ----------
variable "cluster_name" {
  description = "Назва кластера EKS (префікс для IAM-ролі)"
  type        = string
}

variable "oidc_provider_arn" {
  description = "ARN OIDC-провайдера кластера"
  type        = string
}

variable "oidc_provider_url" {
  description = "URL OIDC-провайдера без https://"
  type        = string
}

variable "aws_region" {
  description = "Регіон AWS"
  type        = string
}

variable "ecr_repository_url" {
  description = "URL ECR-репозиторію, куди Kaniko пушить образ"
  type        = string
}

variable "ecr_repository_arn" {
  description = "ARN ECR-репозиторію"
  type        = string
}

# ---------- Git ----------
variable "github_username" {
  description = "Користувач GitHub"
  type        = string
}

variable "github_token" {
  description = "GitHub-токен з правом запису в GitOps-репозиторій"
  type        = string
  sensitive   = true
}

variable "app_repo_url" {
  description = "Репозиторій з Dockerfile"
  type        = string
}

variable "app_repo_branch" {
  description = "Гілка репозиторію застосунку"
  type        = string
}

variable "gitops_repo_url" {
  description = "Репозиторій з Jenkinsfile і Helm-чартом"
  type        = string
}

variable "gitops_repo_branch" {
  description = "Гілка GitOps-репозиторію"
  type        = string
}
