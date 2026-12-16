variable "ecr_name" {
  description = "Назва ECR-репозиторію"
  type        = string
}

variable "scan_on_push" {
  description = "Автоматично сканувати образи на вразливості при push"
  type        = bool
  default     = true
}

variable "image_tag_mutability" {
  description = "MUTABLE або IMMUTABLE"
  type        = string
  default     = "MUTABLE"

  validation {
    condition     = contains(["MUTABLE", "IMMUTABLE"], var.image_tag_mutability)
    error_message = "image_tag_mutability має бути MUTABLE або IMMUTABLE."
  }
}

variable "force_delete" {
  description = "Дозволити видалення репозиторію разом з образами"
  type        = bool
  default     = true
}

variable "max_image_count" {
  description = "Скільки останніх образів зберігати (lifecycle policy)"
  type        = number
  default     = 30
}
