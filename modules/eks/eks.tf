# =====================================================================
# IAM-роль для control plane кластера EKS
# =====================================================================
data "aws_iam_policy_document" "cluster_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "cluster" {
  name               = "${var.cluster_name}-cluster-role"
  assume_role_policy = data.aws_iam_policy_document.cluster_assume_role.json

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "cluster_policy" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# =====================================================================
# Кластер EKS
# =====================================================================
resource "aws_eks_cluster" "main" {
  name     = var.cluster_name
  version  = var.cluster_version
  role_arn = aws_iam_role.cluster.arn

  vpc_config {
    # Control plane отримує ENI в усіх підмережах VPC (публічних і приватних)
    subnet_ids              = concat(var.public_subnet_ids, var.private_subnet_ids)
    endpoint_public_access  = true # доступ kubectl з локальної машини
    endpoint_private_access = true # вузли ходять до API всередині VPC
    public_access_cidrs     = var.public_access_cidrs
  }

  # Доступ до кластера через EKS Access Entries.
  # Користувач/роль, що створює кластер, автоматично отримує права cluster-admin,
  # тож kubectl працює одразу після `aws eks update-kubeconfig`.
  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  tags = var.tags

  depends_on = [aws_iam_role_policy_attachment.cluster_policy]
}

# =====================================================================
# OIDC-провайдер кластера — дає змогу прив'язувати IAM-ролі до
# ServiceAccount (IRSA). Використовують EBS CSI driver і Kaniko в Jenkins.
# =====================================================================
resource "aws_iam_openid_connect_provider" "main" {
  url            = aws_eks_cluster.main.identity[0].oidc[0].issuer
  client_id_list = ["sts.amazonaws.com"]

  tags = var.tags
}

# =====================================================================
# IAM-роль для робочих вузлів (EC2 у Managed Node Group)
# =====================================================================
data "aws_iam_policy_document" "node_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "node" {
  name               = "${var.cluster_name}-node-role"
  assume_role_policy = data.aws_iam_policy_document.node_assume_role.json

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "node_policies" {
  for_each = toset([
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",          # реєстрація вузла в кластері
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",               # мережа подів (VPC CNI)
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly", # pull образів з ECR
  ])

  role       = aws_iam_role.node.name
  policy_arn = each.value
}

# =====================================================================
# Managed Node Group — вузли розміщуються в приватних підмережах
# (вихід в інтернет через NAT Gateway з модуля VPC)
# =====================================================================
resource "aws_eks_node_group" "main" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${var.cluster_name}-nodes"
  node_role_arn   = aws_iam_role.node.arn
  subnet_ids      = var.private_subnet_ids

  instance_types = var.node_instance_types
  capacity_type  = var.node_capacity_type
  disk_size      = var.node_disk_size

  scaling_config {
    desired_size = var.node_desired_size
    min_size     = var.node_min_size
    max_size     = var.node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  tags = var.tags

  depends_on = [aws_iam_role_policy_attachment.node_policies]

  # desired_size може змінювати cluster autoscaler — не перетираємо його
  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}

# =====================================================================
# Add-on metrics-server — потрібен для роботи HPA (метрики CPU подів)
# =====================================================================
resource "aws_eks_addon" "metrics_server" {
  count = var.enable_metrics_server ? 1 : 0

  cluster_name                = aws_eks_cluster.main.name
  addon_name                  = "metrics-server"
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = var.tags

  # Поди add-on'а потребують робочих вузлів
  depends_on = [aws_eks_node_group.main]
}
