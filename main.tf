provider "aws" {
  region = var.aws_region
}

locals {
  cluster_name = "lesson-9-eks"

  # Токен для Kubernetes API. Через exec він видається заново за потреби,
  # тож не протухає під час довгого apply.
  eks_auth = {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.aws_region]
  }
}

provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)

  exec {
    api_version = local.eks_auth.api_version
    command     = local.eks_auth.command
    args        = local.eks_auth.args
  }
}

provider "helm" {
  kubernetes = {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
    exec                   = local.eks_auth
  }
}

# Підключаємо модуль S3 та DynamoDB
module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "goit-devops-lesson-9-tfstate" # має бути глобально унікальним
  table_name  = "terraform-locks-lesson-9"
}

# Підключаємо модуль VPC
module "vpc" {
  source             = "./modules/vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["${var.aws_region}a", "${var.aws_region}b", "${var.aws_region}c"]
  vpc_name           = "lesson-9-vpc"

  # Теги, за якими Kubernetes знаходить підмережі для Service type=LoadBalancer
  public_subnet_tags = {
    "kubernetes.io/role/elb"                      = "1"
    "kubernetes.io/cluster/${local.cluster_name}" = "shared"
  }
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb"             = "1"
    "kubernetes.io/cluster/${local.cluster_name}" = "shared"
  }
}

# Підключаємо модуль ECR
module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "lesson-9-django-app"
  scan_on_push = true
}

# Підключаємо модуль EKS (кластер + EBS CSI driver)
module "eks" {
  source             = "./modules/eks"
  cluster_name       = local.cluster_name
  cluster_version    = "1.35"
  public_subnet_ids  = module.vpc.public_subnet_ids
  private_subnet_ids = module.vpc.private_subnet_ids

  # Три вузли: на t3.medium не більше 17 подів, а тут ще Jenkins, його агенти й Argo CD
  node_instance_types = ["t3.medium"]
  node_desired_size   = 3
  node_min_size       = 2
  node_max_size       = 4

  # Маршрут через NAT має існувати весь час, поки працюють вузли
  depends_on = [module.vpc]
}

# Підключаємо модуль Jenkins (CI)
module "jenkins" {
  source = "./modules/jenkins"

  cluster_name      = module.eks.cluster_name
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_provider_url = module.eks.oidc_provider_url
  aws_region        = var.aws_region

  ecr_repository_url = module.ecr.repository_url
  ecr_repository_arn = module.ecr.repository_arn

  github_username    = var.github_username
  github_token       = var.github_token
  app_repo_url       = var.app_repo_url
  app_repo_branch    = var.app_repo_branch
  gitops_repo_url    = var.gitops_repo_url
  gitops_repo_branch = var.gitops_repo_branch

  allowed_cidrs = var.admin_allowed_cidrs

  # Потрібні робочі вузли та EBS CSI driver
  depends_on = [module.eks]
}

# Підключаємо модуль Argo CD (CD)
module "argo_cd" {
  source = "./modules/argo_cd"

  repo_url           = var.gitops_repo_url
  repo_branch        = var.gitops_repo_branch
  repo_username      = var.gitops_repo_private ? var.github_username : ""
  repo_password      = var.gitops_repo_private ? var.github_token : ""
  ecr_repository_url = module.ecr.repository_url

  allowed_cidrs = var.admin_allowed_cidrs

  depends_on = [module.eks]
}
