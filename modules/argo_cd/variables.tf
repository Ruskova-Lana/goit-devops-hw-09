# ---------- Helm ----------
variable "namespace" {
  description = "Namespace для Argo CD"
  type        = string
  default     = "argocd"
}

variable "chart_version" {
  description = "Версія Helm-чарта argo/argo-cd"
  type        = string
  default     = "10.20.12"
}

variable "allowed_cidrs" {
  description = "CIDR-блоки, з яких доступний веб-інтерфейс"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

# ---------- Git ----------
variable "repo_url" {
  description = "Git-репозиторій з Helm-чартом застосунку"
  type        = string
}

variable "repo_branch" {
  description = "Гілка, за якою стежить Argo CD"
  type        = string
  default     = "main"
}

variable "repo_username" {
  description = "Користувач Git (лише для приватного репозиторію)"
  type        = string
  default     = ""
}

variable "repo_password" {
  description = "Токен Git (лише для приватного репозиторію)"
  type        = string
  default     = ""
  sensitive   = true
}

# ---------- Застосунок ----------
variable "app_name" {
  description = "Назва Argo CD Application і Helm-релізу"
  type        = string
  default     = "django-app"
}

variable "app_namespace" {
  description = "Namespace, куди розгортається застосунок"
  type        = string
  default     = "django-app"
}

variable "app_chart_path" {
  description = "Шлях до Helm-чарта в репозиторії"
  type        = string
  default     = "charts/django-app"
}

variable "ecr_repository_url" {
  description = "URL ECR-репозиторію (передається в чарт як image.repository)"
  type        = string
}
