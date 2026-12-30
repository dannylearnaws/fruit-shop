locals {
  aws = "arn:aws:iam::aws:policy"
  trust = { for who in ["eks", "ec2", "eks-fargate-pods", "pods.eks"] : who => jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "${who}.amazonaws.com" }
      Action    = who == "pods.eks" ? ["sts:AssumeRole", "sts:TagSession"] : ["sts:AssumeRole"]
    }]
  }) }
}

# --- the control plane
resource "aws_iam_role" "boss" {
  name               = "fruit-shop-boss"
  assume_role_policy = local.trust["eks"]
}

resource "aws_iam_role_policy_attachment" "boss" {
  role       = aws_iam_role.boss.name
  policy_arn = "${local.aws}/AmazonEKSClusterPolicy"
}

# --- the computers
resource "aws_iam_role" "server" {
  name               = "fruit-shop-server"
  assume_role_policy = local.trust["ec2"]
}

resource "aws_iam_role_policy_attachment" "server" {
  for_each   = toset(["AmazonEKSWorkerNodePolicy", "AmazonEKS_CNI_Policy", "AmazonEC2ContainerRegistryPullOnly"])
  role       = aws_iam_role.server.name
  policy_arn = "${local.aws}/${each.key}"
}

# --- Fargate
resource "aws_iam_role" "fargate" {
  name               = "fruit-shop-fargate"
  assume_role_policy = local.trust["eks-fargate-pods"]
}

resource "aws_iam_role_policy_attachment" "fargate" {
  role       = aws_iam_role.fargate.name
  policy_arn = "${local.aws}/AmazonEKSFargatePodExecutionRolePolicy"
}

# --- Argo CD: its pods in the control cluster get this role (Pod Identity) ...
resource "aws_iam_role" "argocd" {
  name               = "fruit-shop-argocd"
  assume_role_policy = local.trust["pods.eks"]
}

resource "aws_eks_addon" "pod_identity" {
  for_each     = { for n, c in local.servers : n => c if n == "control" }
  cluster_name = aws_eks_cluster.all[each.key].name
  addon_name   = "eks-pod-identity-agent"
}

resource "aws_eks_pod_identity_association" "argocd" {
  for_each        = toset(["argocd-application-controller", "argocd-server", "argocd-applicationset-controller"])
  cluster_name    = aws_eks_cluster.all["control"].name
  namespace       = "argocd"
  service_account = each.key
  role_arn        = aws_iam_role.argocd.arn
}

# ... and in every shop cluster, this role stands on the guest list.
resource "aws_eks_access_entry" "argocd" {
  for_each      = local.shops
  cluster_name  = aws_eks_cluster.all[each.key].name
  principal_arn = aws_iam_role.argocd.arn
}

resource "aws_eks_access_policy_association" "argocd" {
  for_each      = local.shops
  cluster_name  = aws_eks_cluster.all[each.key].name
  principal_arn = aws_iam_role.argocd.arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
  access_scope { type = "cluster" }
  depends_on = [aws_eks_access_entry.argocd]
}

# --- the controller for the door: one role for every shop cluster
resource "aws_iam_openid_connect_provider" "shop" {
  for_each       = local.shops
  url            = aws_eks_cluster.all[each.key].identity[0].oidc[0].issuer
  client_id_list = ["sts.amazonaws.com"]
}

resource "aws_iam_role" "door" {
  for_each = local.shops
  name     = "fruit-shop-door-${each.key}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.shop[each.key].arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = { StringEquals = {
        "${trimprefix(aws_eks_cluster.all[each.key].identity[0].oidc[0].issuer, "https://")}:sub" = "system:serviceaccount:kube-system:door"
      } }
    }]
  })
}

resource "aws_iam_role_policy" "door" {
  for_each = local.shops
  role     = aws_iam_role.door[each.key].name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Resource = "*", Action = ["ec2:Describe*", "elasticloadbalancing:Describe*"] },
      { Effect = "Allow", Resource = aws_lb_target_group.web.arn, Action = ["elasticloadbalancing:RegisterTargets", "elasticloadbalancing:DeregisterTargets"] },
    ]
  })
}
