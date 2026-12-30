# for_each makes one cluster for every name in our list.
resource "aws_eks_cluster" "all" {
  for_each = local.clusters
  name     = each.key
  version  = "1.37"
  role_arn = aws_iam_role.boss.arn

  vpc_config {
    subnet_ids = concat(values(aws_subnet.public)[*].id, values(aws_subnet.private)[*].id)
  }

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = true
  }

  depends_on = [aws_iam_role_policy_attachment.boss, aws_route_table_association.public, aws_route_table_association.private]
}

# The clusters may talk to each other, but only inside of our network.
resource "aws_vpc_security_group_ingress_rule" "inside" {
  for_each          = aws_eks_cluster.all
  security_group_id = each.value.vpc_config[0].cluster_security_group_id
  cidr_ipv4         = aws_vpc.shop.cidr_block
  ip_protocol       = "-1"
}

# The computers, for the clusters of the kind "servers"
resource "aws_eks_node_group" "servers" {
  for_each        = local.servers
  cluster_name    = aws_eks_cluster.all[each.key].name
  node_group_name = "servers"
  node_role_arn   = aws_iam_role.server.arn
  subnet_ids      = values(aws_subnet.public)[*].id
  instance_types  = [var.server_type]

  scaling_config {
    min_size     = each.value.servers
    desired_size = each.value.servers
    max_size     = each.value.servers
  }

  depends_on = [aws_iam_role_policy_attachment.server]
}

# kubectl top, and the autoscaler
resource "aws_eks_addon" "metrics" {
  for_each     = local.servers
  cluster_name = aws_eks_cluster.all[each.key].name
  addon_name   = "metrics-server"
  depends_on   = [aws_eks_node_group.servers]
}

# No computers at all: AWS finds a place for every pod.
resource "aws_eks_fargate_profile" "all_pods" {
  for_each               = local.fargate
  cluster_name           = aws_eks_cluster.all[each.key].name
  fargate_profile_name   = "all-pods"
  pod_execution_role_arn = aws_iam_role.fargate.arn
  subnet_ids             = values(aws_subnet.private)[*].id

  selector { namespace = "shop" }
  selector { namespace = "kube-system" }
}

resource "aws_eks_addon" "dns" {
  for_each                    = local.fargate
  cluster_name                = aws_eks_cluster.all[each.key].name
  addon_name                  = "coredns"
  resolve_conflicts_on_create = "OVERWRITE"
  configuration_values = jsonencode({
    computeType  = "Fargate"
    replicaCount = 1 # every pod costs a place, and we have only 48
    resources    = { requests = { cpu = "100m", memory = "70Mi" }, limits = { memory = "170Mi" } }
  })
  depends_on = [aws_eks_fargate_profile.all_pods]
}
