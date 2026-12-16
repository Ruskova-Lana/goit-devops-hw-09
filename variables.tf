variable "aws_region" {
  description = "Регіон AWS для всіх ресурсів"
  type        = string
  default     = "us-west-2"
}

# ---------- Git ----------
variable "github_username" {
  description = "Користувач GitHub, від імені якого Jenkins пушить зміни"
  type        = string
  default     = "Ruskova-Lana"
}

variable "github_token" {
  description = "GitHub Personal Access Token з правом запису (Contents: Read and write) у GitOps-репозиторій"
  type        = string
  sensitive   = true
}

variable "app_repo_url" {
  description = "Репозиторій з кодом Django і Dockerfile"
  type        = string
  default     = "https://github.com/Ruskova-Lana/goit-devops-hw-04.git"
}

variable "app_repo_branch" {
  description = "Гілка репозиторію застосунку, яку збирає Jenkins"
  type        = string
  default     = "lesson-4"
}

variable "gitops_repo_url" {
  description = "Репозиторій з Jenkinsfile і Helm-чартом (цей проєкт). Jenkins оновлює в ньому тег, Argo CD за ним стежить"
  type        = string
  default     = "https://github.com/Ruskova-Lana/goit-devops-hw-09.git"
}

variable "gitops_repo_branch" {
  description = "Гілка GitOps-репозиторію"
  type        = string
  default     = "main"
}

variable "gitops_repo_private" {
  description = "true, якщо GitOps-репозиторій приватний: Argo CD отримає github_token для читання"
  type        = bool
  default     = false
}

# ---------- Доступ ----------
variable "admin_allowed_cidrs" {
  description = "CIDR-блоки, з яких відкриваються веб-інтерфейси Jenkins і Argo CD"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
