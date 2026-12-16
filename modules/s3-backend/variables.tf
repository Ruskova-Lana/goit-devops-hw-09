variable "bucket_name" {
  description = "Назва S3-бакета для зберігання стейтів (глобально унікальна)"
  type        = string
}

variable "table_name" {
  description = "Назва таблиці DynamoDB для блокування стейтів"
  type        = string
  default     = "terraform-locks"
}

variable "force_destroy" {
  description = "Дозволити видалення бакета разом з усіма об'єктами та версіями"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Додаткові теги для ресурсів"
  type        = map(string)
  default     = {}
}
