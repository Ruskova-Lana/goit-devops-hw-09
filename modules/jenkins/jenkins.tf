locals {
  agent_service_account = "jenkins-agent"
}

resource "kubernetes_namespace_v1" "jenkins" {
  metadata {
    name = var.namespace
  }

  # Видалення чекає, поки зникнуть усі ресурси namespace, зокрема LoadBalancer
  timeouts {
    delete = "10m"
  }
}

# Диски gp3 через EBS CSI driver
resource "kubernetes_storage_class_v1" "gp3" {
  metadata {
    name = "jenkins-gp3"
  }

  storage_provisioner    = "ebs.csi.aws.com"
  reclaim_policy         = "Delete"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true

  parameters = {
    type      = "gp3"
    encrypted = "true"
  }
}

# GitHub-токен. Jenkins читає його через JCasC як credential "github-token"
resource "kubernetes_secret_v1" "github" {
  metadata {
    name      = "github-credentials"
    namespace = kubernetes_namespace_v1.jenkins.metadata[0].name
  }

  data = {
    username = var.github_username
    token    = var.github_token
  }
}

# =====================================================================
# IAM-роль для агентів (IRSA): Kaniko пушить в ECR без статичних ключів AWS
# =====================================================================
resource "aws_iam_role" "agent" {
  name = "${var.cluster_name}-jenkins-agent-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = var.oidc_provider_arn }
      Condition = {
        StringEquals = {
          "${var.oidc_provider_url}:sub" = "system:serviceaccount:${var.namespace}:${local.agent_service_account}"
          "${var.oidc_provider_url}:aud" = "sts.amazonaws.com"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "agent_ecr" {
  name = "ecr-push"
  role = aws_iam_role.agent.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
        ]
        Resource = var.ecr_repository_arn
      },
    ]
  })
}

# =====================================================================
# Jenkins
# =====================================================================
resource "helm_release" "jenkins" {
  name       = "jenkins"
  namespace  = kubernetes_namespace_v1.jenkins.metadata[0].name
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = var.chart_version

  wait    = true
  timeout = 900 # перший старт завантажує плагіни

  values = [
    templatefile("${path.module}/values.yaml", {
      storage_class         = kubernetes_storage_class_v1.gp3.metadata[0].name
      storage_size          = var.storage_size
      allowed_cidrs         = jsonencode(var.allowed_cidrs)
      agent_service_account = local.agent_service_account
      agent_role_arn        = aws_iam_role.agent.arn
      github_secret_name    = kubernetes_secret_v1.github.metadata[0].name
      aws_region            = var.aws_region
      ecr_repository_url    = var.ecr_repository_url
      app_repo_url          = var.app_repo_url
      app_repo_branch       = var.app_repo_branch
      gitops_repo_url       = var.gitops_repo_url
      gitops_repo_branch    = var.gitops_repo_branch
    })
  ]

  depends_on = [aws_iam_role_policy.agent_ecr]
}

# Адреса LoadBalancer і згенерований чартом пароль — для outputs
data "kubernetes_service_v1" "jenkins" {
  metadata {
    name      = helm_release.jenkins.name
    namespace = helm_release.jenkins.namespace
  }
}

data "kubernetes_secret_v1" "jenkins" {
  metadata {
    name      = helm_release.jenkins.name
    namespace = helm_release.jenkins.namespace
  }
}
