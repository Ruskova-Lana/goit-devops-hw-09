variable "cluster_name" {
  description = "Назва кластера EKS"
  type        = string
}

variable "cluster_version" {
  description = "Версія Kubernetes"
  type        = string
  default     = "1.35"
}

variable "public_subnet_ids" {
  description = "ID публічних підмереж (для LoadBalancer і control plane)"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "ID приватних підмереж (для робочих вузлів)"
  type        = list(string)
}

variable "public_access_cidrs" {
  description = "CIDR-блоки, з яких дозволено доступ до публічного API кластера"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "node_instance_types" {
  description = "Типи EC2-інстансів для вузлів"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_capacity_type" {
  description = "ON_DEMAND або SPOT"
  type        = string
  default     = "ON_DEMAND"

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.node_capacity_type)
    error_message = "node_capacity_type має бути ON_DEMAND або SPOT."
  }
}

variable "node_disk_size" {
  description = "Розмір диска вузла (GiB)"
  type        = number
  default     = 20
}

variable "node_desired_size" {
  description = "Бажана кількість вузлів"
  type        = number
  default     = 2
}

variable "node_min_size" {
  description = "Мінімальна кількість вузлів"
  type        = number
  default     = 1
}

variable "node_max_size" {
  description = "Максимальна кількість вузлів"
  type        = number
  default     = 3
}

variable "enable_metrics_server" {
  description = "Встановити add-on metrics-server (потрібен для HPA)"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Додаткові теги для ресурсів"
  type        = map(string)
  default     = {}
}
