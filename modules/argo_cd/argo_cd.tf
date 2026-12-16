resource "kubernetes_namespace_v1" "argocd" {
  metadata {
    name = var.namespace
  }

  timeouts {
    delete = "10m"
  }
}

# Namespace застосунку керується Terraform, щоб destroy дочекався
# видалення LoadBalancer застосунку до видалення кластера і VPC
resource "kubernetes_namespace_v1" "app" {
  metadata {
    name = var.app_namespace
  }

  timeouts {
    delete = "10m"
  }
}

# =====================================================================
# Argo CD
# =====================================================================
resource "helm_release" "argo_cd" {
  name       = "argocd"
  namespace  = kubernetes_namespace_v1.argocd.metadata[0].name
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.chart_version

  wait    = true
  timeout = 600

  values = [
    file("${path.module}/values.yaml"),
    yamlencode({
      server = {
        service = {
          loadBalancerSourceRanges = var.allowed_cidrs
        }
      }
    }),
  ]
}

# =====================================================================
# Applications і repositories — локальний чарт ./charts.
# Окремий реліз, бо CRD Application з'являється лише після встановлення Argo CD
# =====================================================================
resource "helm_release" "argo_apps" {
  name      = "argocd-apps"
  namespace = kubernetes_namespace_v1.argocd.metadata[0].name
  chart     = "${path.module}/charts"

  # При destroy чекаємо, поки Argo CD прибере ресурси застосунку (finalizer)
  wait    = true
  timeout = 600

  values = [
    yamlencode({
      applications = [{
        name           = var.app_name
        namespace      = kubernetes_namespace_v1.app.metadata[0].name
        repoURL        = var.repo_url
        targetRevision = var.repo_branch
        path           = var.app_chart_path
        parameters = [{
          name  = "image.repository"
          value = var.ecr_repository_url
        }]
      }]
      repositories = [{
        name     = "gitops-repo"
        url      = var.repo_url
        username = var.repo_username
      }]
    })
  ]

  set_sensitive = [{
    name  = "repositories[0].password"
    value = var.repo_password
  }]

  depends_on = [helm_release.argo_cd]
}

# Адреса LoadBalancer і початковий пароль — для outputs
data "kubernetes_service_v1" "argocd_server" {
  metadata {
    name      = "${helm_release.argo_cd.name}-server"
    namespace = helm_release.argo_cd.namespace
  }
}

data "kubernetes_secret_v1" "initial_admin" {
  metadata {
    name      = "argocd-initial-admin-secret"
    namespace = helm_release.argo_cd.namespace
  }
}
