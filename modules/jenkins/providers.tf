# Провайдери налаштовуються в кореневому main.tf, модуль лише оголошує потрібні.
# Якби блоки provider були тут, для модуля не працював би depends_on.
terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
  }
}
